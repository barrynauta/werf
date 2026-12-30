# The test host

Starts a built plugin as Werf does, with the same profile and environment, sends one call, and checks the answer against `../protocol/schemas`. It needs no build of Werf.

```sh
cd plugins/test-host
swift run plugin-test-host ../rename-pattern/build/rename-pattern action rename call.json
```

`call.json` holds the arguments of the call. `protocol/schemas/<kind>.call.json` says which.

In a test, use the library `PluginTestHost`; every plugin here does.

It is small on purpose. It does not check the rules that need a pane or the disk, does not watch memory, and keeps no yes. For those, use `werfcore-test plugin call` of Werf.

`profiles/` has the two profiles of the trial. The tests of Werf check that they are the ones that Werf writes.
