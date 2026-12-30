"""Made-up files for the previews, and a server on 127.0.0.1 that counts who connects."""
import pathlib, random, socketserver, struct, subprocess, tempfile, threading, zlib


def png(place, width=60, height=40, color=(200, 80, 40), seed=None):
    """A picture of one colour, of a rule for each pixel, or with a seed of noise, which is large."""
    noise = random.Random(seed) if seed is not None else None
    def line(y):
        if noise:
            return noise.randbytes(3 * width)
        return b"".join(bytes(color(x, y)) for x in range(width)) if callable(color) else bytes(color) * width
    def part(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    raw = b"".join(b"\0" + line(y) for y in range(height))
    place = pathlib.Path(place)
    place.parent.mkdir(parents=True, exist_ok=True)
    head = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    place.write_bytes(b"\x89PNG\r\n\x1a\n" + part(b"IHDR", head) + part(b"IDAT", zlib.compress(raw, 1)) + part(b"IEND", b""))
    return place


def photo(place, width=600, height=400, seed=1):
    """A JPEG with noise."""
    place = pathlib.Path(place)
    place.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        source = png(f"{folder}/a.png", width, height, seed=seed)
        subprocess.run(["/usr/bin/sips", "-s", "format", "jpeg", source, "--out", place], check=True, capture_output=True)
    return place


def sound(place, seconds=2):
    """A WAV without a tone."""
    data = b"\0\0" * int(8000 * seconds)
    head = b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt " + struct.pack("<IHHIIHH", 16, 1, 1, 8000, 16000, 2, 16)
    pathlib.Path(place).write_bytes(head + b"data" + struct.pack("<I", len(data)) + data)


class Server:
    """Counts every connection, whatever it asks for."""

    def __enter__(self):
        self.count = 0
        outer = self
        class Handler(socketserver.BaseRequestHandler):
            def handle(self):
                outer.count += 1
                self.request.recv(4096)
                self.request.sendall(b"HTTP/1.0 404 Not Found\r\nContent-Length: 0\r\n\r\n")
        self.server = socketserver.ThreadingTCPServer(("127.0.0.1", 0), Handler)
        self.server.daemon_threads = True
        self.port = self.server.server_address[1]
        self.url = f"http://127.0.0.1:{self.port}"
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        return self

    def __exit__(self, *_):
        self.server.shutdown()
        self.server.server_close()


def pdf(place, widths):
    """A PDF with a page of each width, without a program of the Mac."""
    parts = [b"<< /Type /Catalog /Pages 2 0 R >>", b"<< /Type /Pages /Count %d /Kids [%s] >>" % (len(widths), b" ".join(b"%d 0 R" % (i + 3) for i in range(len(widths))))]
    parts += [b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 %d 100] >>" % width for width in widths]
    data, places = b"%PDF-1.4\n", []
    for number, part in enumerate(parts, 1):
        places.append(len(data))
        data += b"%d 0 obj\n%s\nendobj\n" % (number, part)
    table = len(data)
    data += b"xref\n0 %d\n0000000000 65535 f \n" % (len(parts) + 1) + b"".join(b"%010d 00000 n \n" % one for one in places)
    data += b"trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % (len(parts) + 1, table)
    pathlib.Path(place).write_bytes(data)
