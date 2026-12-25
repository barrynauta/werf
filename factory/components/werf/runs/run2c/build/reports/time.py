"""The times of decision Q1. Run from the package folder, after ./stack.sh up: python3 reports/time.py"""
import json,os,subprocess,tempfile,time,shutil
tool=os.path.abspath('build/werfcore-test'); out={}
for n in (10,2000):
    base=tempfile.mkdtemp(prefix='werf-time-'); r=base+'/r'; os.makedirs(r+'/a'); os.makedirs(r+'/b')
    for i in range(n):
        open(f'{r}/a/{i}','w').write(f'file {i}')
        if i%10==0: open(f'{r}/b/{i}','w').write('old')
    q=base+'/q'; json.dump(dict(origin='user',action='move',items=[f'a/{i}' for i in range(n)],to='b'),open(q,'w'))
    t=[]
    for k in range(20):
        s=time.perf_counter(); p=subprocess.run([tool,'--root',r,'--json','plan',q],capture_output=True); t.append((time.perf_counter()-s)*1000); assert p.returncode==0
    t.sort(); print(n,'plan ms: median %.0f, 19th of 20 %.0f, slowest %.0f'%(t[9],t[18],t[19]))
    open(q+'p','wb').write(p.stdout); open(q+'c','w').write('{"all":"keepBoth"}')
    s=time.perf_counter(); p=subprocess.run([tool,'--root',r,'--json','run',q+'p','--choices',q+'c'],capture_output=True); print(n,'run s %.2f'%(time.perf_counter()-s),p.returncode,len(os.listdir(r+'/b')))
    shutil.rmtree(base)
