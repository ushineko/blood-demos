# blood-demos

Runnable lessons for [Blood](https://github.com/anomalyco/blood), a compiled language from the company behind
OpenCode. The lessons cover the language, its bindings and its tooling, and they test whether Blood can build
desktop programs that look like the ushineko tools.

This is an experiment. The plan is in
[specs/001-blood-demo-bench.md](specs/001-blood-demo-bench.md).

## Status

All twelve lessons are written.

| Directory | Content |
|---|---|
| [`lessons/01-language`](lessons/01-language/README.md) | Structs, enums, `match`, typed failures, ownership, closures |
| [`lessons/02-effects`](lessons/02-effects/README.md) | Naming the services a function uses, and replacing them in tests |
| [`lessons/03-concurrency`](lessons/03-concurrency/README.md) | `all`, `race`, timeouts, and tests in virtual time |
| [`lessons/04-testing`](lessons/04-testing/README.md) | Property tests that shrink their input, and a model checker |
| [`lessons/05-bindings`](lessons/05-bindings/README.md) | C libraries, C and JavaScript calling Blood, running other programs |
| [`lessons/06-crypto-tls`](lessons/06-crypto-tls/README.md) | Hashing, signing, encryption and TLS on two backends, all unaudited |
| [`lessons/07-tooling`](lessons/07-tooling/README.md) | `check`, `lint`, `map`, `show`, `bench`, `profile`, `lsp` |
| [`lessons/08-standard-library`](lessons/08-standard-library/README.md) | Strings, lists, maps, sets, sorting, JSON, time, files |
| [`lessons/09-rest-services`](lessons/09-rest-services/README.md) | Two REST services, and what happens when one is slow or down |
| [`lessons/10-web-ui`](lessons/10-web-ui/README.md) | A web page that runs Blood rules as WebAssembly |
| [`lessons/11-gui`](lessons/11-gui/README.md) | A desktop program with the look of the ushineko tools |
| [`lessons/12-capstone`](lessons/12-capstone/README.md) | A tracker: a server with a database, a desktop client and a terminal client |
| [`desygn`](desygn) | The package behind both desktop programs: nine colour schemes, widgets and the window |
| [`spikes/live-window`](spikes/live-window/README.md) | A native window that stores its clicks in SQLite |

## Before using Blood for real work

- **Early pre-alpha.** Upstream promises no backward compatibility before 1.0. This repository pins 0.0.30.
- **Security fixes come only in new versions.** On 2026-12-31 upstream published four
  [advisories](https://github.com/anomalyco/blood/security/advisories) for 0.0.29, hours after its release, and fixed them
  in 0.0.30. Check that page before using the pinned version.
- **Memory safety has gaps.** Upstream's
  [security policy](https://github.com/anomalyco/blood/blob/v0.0.30/.github/SECURITY.md) says that the
  ownership checker "still accepts some unsafe programs".
- **Crypto and TLS are unaudited.** That covers Blood's own implementations and its bindings to AWS-LC.
  Using either in production is a risk to assess. The options are to commission an audit of the code in use,
  or to terminate TLS in front of Blood with software such as Caddy or nginx.
- **Native packages are trusted code.** `ui` and the AWS-LC bindings run C with the user's privileges.

## Set up

[docs/runbook-linux.md](docs/runbook-linux.md) covers a Linux machine from nothing: system packages, Blood, `wgpu-native`,
common failures, upgrading and removal. Its commands are tested in clean Ubuntu and Debian containers.

With the tools installed:

```sh
scripts/setup.sh
scripts/check.sh
source scripts/env.sh
```

`check.sh` also runs the commands in each lesson's README and compares their output. `setup.sh` and `check.sh` take
`--no-gui`, which skips everything that needs `wgpu-native`, and `--no-browser`, which skips the test in Chromium. `env.sh` puts `blood` in the current shell only.

## License

[MIT](LICENSE)
