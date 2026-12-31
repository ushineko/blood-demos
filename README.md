# blood-demos

Runnable lessons for [Blood](https://github.com/anomalyco/blood), a compiled language from the company behind
OpenCode. The lessons cover the language, its bindings and its tooling, and they test whether Blood can build
desktop programs that look like the ushineko tools.

This is an experiment. The plan is in
[specs/001-blood-demo-bench.md](specs/001-blood-demo-bench.md).

## Status

Phases 1 and 2 of 5 are written. Lessons on C and WebAssembly bindings, crypto and TLS, and a GUI in the ushineko
style come next.

| Directory | Content |
|---|---|
| [`lessons/01-language`](lessons/01-language/README.md) | Structs, enums, `match`, typed failures, ownership, closures |
| [`lessons/02-effects`](lessons/02-effects/README.md) | Naming the services a function uses, and replacing them in tests |
| [`lessons/03-concurrency`](lessons/03-concurrency/README.md) | `all`, `race`, timeouts, and tests in virtual time |
| [`lessons/04-testing`](lessons/04-testing/README.md) | Property tests that shrink their input, and a model checker |
| [`lessons/07-tooling`](lessons/07-tooling/README.md) | `check`, `lint`, `map`, `show`, `bench`, `profile`, `lsp` |
| [`spikes/live-window`](spikes/live-window/README.md) | A native window that stores its clicks in SQLite |

## Before using Blood for real work

- **Early pre-alpha.** Upstream promises no backward compatibility before 1.0. This repository pins 0.0.29.
- **Memory safety has gaps.** Upstream's
  [security policy](https://github.com/anomalyco/blood/blob/v0.0.29/.github/SECURITY.md) says that the
  ownership checker "still accepts some unsafe programs".
- **Crypto and TLS are unaudited.** That covers Blood's own implementations and its bindings to AWS-LC.
  Using either in production is a risk to assess. The options are to commission an audit of the code in use,
  or to terminate TLS in front of Blood with software such as Caddy or nginx.
- **Native packages are trusted code.** `ui` and the AWS-LC bindings run C with the user's privileges.

## Install

Tested on Linux x86-64 only (CachyOS). Nothing here needs root, except distribution packages that are missing.

1. **Tools**: Clang 19 or newer and `shellcheck`. The window test also needs `Xvfb`, `weston`, `xdotool`,
   `sqlite3` and ImageMagick. The `ui` package needs a Vulkan driver and the development files for Wayland,
   XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig.

2. **Blood 0.0.29**, into `~/.blood`. Read the installer before running it:

   ```sh
   curl -fsSLO https://raw.githubusercontent.com/anomalyco/blood/v0.0.29/tools/install/install.sh
   less install.sh
   sh install.sh --version 0.0.29
   ```

3. **wgpu-native v29.0.1.1**, into `~/.local/wgpu-native`:

   ```sh
   curl -fsSLO https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-x86_64-release.zip
   echo '95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a  wgpu-linux-x86_64-release.zip' | sha256sum -c -
   unzip wgpu-linux-x86_64-release.zip -d ~/.local/wgpu-native
   ```

4. **This repository**:

   ```sh
   scripts/setup.sh
   scripts/check.sh
   ```

`check.sh` also runs the commands in each lesson's README and compares their output. Both scripts take `--no-gui`, which skips step 3 and the window test.

To use `blood` directly, run `source scripts/env.sh`. It changes the current shell only.

## Uninstall

`~/.blood`, `~/.cache/blood` and `~/.local/wgpu-native` hold everything installed by steps 2 to 4.

## License

[MIT](LICENSE)
