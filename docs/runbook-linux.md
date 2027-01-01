# Runbook: set up Blood on Linux

Takes a Linux x86-64 machine from nothing to a passing `scripts/check.sh`. Only step 1 needs root. Everything else goes
into the home directory.

| System | State |
|---|---|
| Ubuntu 26.04 | Every step run in a clean container by `scripts/test-runbook.sh`, except Chromium and its test |
| Debian 13 | Every step run in a clean container by `scripts/test-runbook.sh` |
| Ubuntu 24.04 | Works without the window, in a clean container with `--no-gui`. Clang and ImageMagick are too old by default |
| Arch and CachyOS | Everyday use on CachyOS. The package names were checked, and the install command was not run on a clean system |
| Fedora | **Not tested.** The package names are a starting point |
| ARM64 | **Not tested.** Upstream publishes a build |

## 1. Install the system packages

Debian and Ubuntu:

```sh
sudo apt-get update
sudo apt-get install -y ca-certificates curl git unzip clang lld shellcheck nodejs zlib1g-dev tmux sqlite3 \
    libwayland-dev libxcb1-dev libxcb-randr0-dev libxkbcommon-dev libfreetype-dev libharfbuzz-dev libfontconfig-dev \
    libvulkan1 mesa-vulkan-drivers fonts-dejavu-core xvfb weston xdotool imagemagick
```

Lesson 10 tests its page in Chromium. On Debian:

```sh debian
sudo apt-get install -y chromium
```

On Ubuntu, `sudo snap install chromium` installs it. That version was **not tested** with lesson 10. Google Chrome also
works: `env.sh` finds `google-chrome`, and `CHROME` names any other browser.

Arch and CachyOS:

```text
sudo pacman -S --needed curl git unzip clang lld shellcheck nodejs zlib tmux sqlite \
    wayland libxcb libxkbcommon freetype2 harfbuzz fontconfig \
    vulkan-icd-loader ttf-dejavu xorg-server-xvfb weston xdotool imagemagick chromium
```

Also install the Vulkan driver for the graphics card: `vulkan-radeon`, `vulkan-intel` or `nvidia-utils`.

Fedora, not tested:

```text
sudo dnf install curl git unzip clang lld ShellCheck nodejs zlib-devel tmux sqlite \
    wayland-devel libxcb-devel libxkbcommon-devel freetype-devel harfbuzz-devel fontconfig-devel \
    vulkan-loader mesa-vulkan-drivers dejavu-sans-fonts xorg-x11-server-Xvfb weston xdotool ImageMagick chromium
```

**Check:** `clang --version` has to say 19 or newer.

For everything except lesson 11, the desktop client of lesson 12, `desygn` and the spike, `clang`, `lld`, `shellcheck`,
`nodejs`, `curl`, `tmux`, `sqlite3` and zlib are enough, plus Chromium for lesson 10.

## 2. Install Blood 0.0.30

This writes to `~/.blood` and nowhere else. The installer compares the download with the release's SHA-256 list. Read
`install.sh` before running it.

```sh
work="$(mktemp -d)"
curl -fsSL -o "$work/install.sh" https://raw.githubusercontent.com/anomalyco/blood/v0.0.30/tools/install/install.sh
sh "$work/install.sh" --version 0.0.30
"$HOME/.blood/bin/blood" --version
```

**Optional:** with the GitHub CLI, `gh release verify v0.0.30 --repo anomalyco/blood` checks that the release is signed by
the project.

## 3. Install wgpu-native v29.0.1.1

Only the programs with a window need it. It goes to `~/.local/wgpu-native`.

```sh
work="$(mktemp -d)"
curl -fsSL -o "$work/wgpu.zip" https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-x86_64-release.zip
echo "95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a  $work/wgpu.zip" | sha256sum -c -
mkdir -p "$HOME/.local/wgpu-native"
unzip -q "$work/wgpu.zip" -d "$HOME/.local/wgpu-native"
```

## 4. Get this repository and check everything

```sh
git clone https://github.com/ushineko/blood-demos.git
cd blood-demos
scripts/setup.sh
scripts/check.sh
```

`setup.sh` names anything that is missing or has the wrong version, and downloads the pinned packages. `check.sh` ends
with `All checks passed.`

Without step 3, give both scripts `--no-gui`. Without Chromium, give both `--no-browser`.

## 5. Use it

```text
source scripts/env.sh
blood run language.main
```

`env.sh` changes the current shell only. To have `blood` in every shell, add this line to `~/.bashrc` or `~/.zshrc`:

```text
export PATH="$HOME/.blood/bin:$PATH"
```

## When something fails

| Message | Cause | Fix |
|---|---|---|
| `missing  clang 19 or newer` | An older distribution, such as Ubuntu 24.04 | Install `clang-19` and `lld-19`, and put `/usr/lib/llvm-19/bin` first in `PATH` |
| `missing  blood 0.0.30 (found ...)` | Another version is the default | `blood toolchain install 0.0.30` |
| `missing  wgpu-native v29.0.1.1` | Step 3 was skipped, or it is somewhere else | Repeat step 3, or set `WGPU_NATIVE_PREFIX` to its directory |
| The window test finds no graphics adapter | No Vulkan driver | Install the driver for the card, or `mesa-vulkan-drivers` for software rendering |
| `syntax_error` in a lesson that was not changed | All lessons load together | The message names the file with the mistake |
| `missing  chromium` | No browser was found | Install it, set `CHROME` to a browser based on Chromium, or use `--no-browser` |
| `error: source is unavailable` or `error: the compiler store could not be read` | Seen a few times with Blood 0.0.29 and 0.0.30, with many Blood commands running at the same time. The cause is not known | Run the command again. For the second message, `check.sh` does that once by itself and prints `again` |
| No message, but every command takes seconds, also when nothing changed | Seen once in Blood 0.0.29: the cache of a checkout had 1.2 GB and no longer took new results. The cause is not known | Delete the directory that `grep -l "$PWD\"" ~/.cache/blood/v1/ws/*/origin` names. Blood makes it again |
| A package download fails | No network, or a proxy | Run `scripts/setup.sh` again. Finished downloads are kept |

## Upgrade Blood

The version is pinned, so an upgrade is a change to this repository. Read the release notes first, because Blood still
makes breaking changes.

1. `blood toolchain install X.Y.Z`
2. Change `toolchain` in `workspace.blood`.
3. `blood pkg update`, then `scripts/check.sh`.

To go back, restore `workspace.blood` and `package.lock` with git. Both versions stay installed.

Look at the [security advisories](https://github.com/anomalyco/blood/security/advisories) regularly. Blood has no tool
that checks for them.

## Remove everything

`~/.blood`, `~/.cache/blood` and `~/.local/wgpu-native` hold everything that steps 2 to 4 installed. Delete those
directories and the clone. Remove the `PATH` line if it was added. The system packages from step 1 stay.
