#!/usr/bin/env bash
# Follow docs/runbook-linux.md in a clean container, as a user with sudo.
#
# usage: scripts/test-runbook.sh [IMAGE]    default: ubuntu:26.04
#
# It runs the runbook's ```sh blocks in order. `git clone` gets the working copy, committed or not, in
# place of GitHub. The container is removed afterwards; the image stays.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
image="${1:-ubuntu:26.04}"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
chmod 755 "$work"

mkdir "$work/repo"
(cd "$root" && git ls-files -co --exclude-standard -z | xargs -0 cp --parents -t "$work/repo")
git -C "$work/repo" init -q -b main
git -C "$work/repo" add -A
git -C "$work/repo" -c user.name=test -c user.email=test@example.invalid commit -q -m test
{
    printf 'set -euxo pipefail\ncd\n'
    awk '/^```/ {p = ($0 == "```sh"); next} p' "$root/docs/runbook-linux.md"
} >"$work/steps.sh"

docker run --rm -v "$work:/work:ro" "$image" bash -c '
    set -e
    apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq sudo git >/dev/null
    useradd -m -s /bin/bash dev
    echo "dev ALL=(ALL) NOPASSWD: ALL" >/etc/sudoers.d/dev
    git config --system url.file:///work/repo.insteadOf https://github.com/ushineko/blood-demos.git
    git config --system safe.directory "*"
    exec sudo -u dev -H env DEBIAN_FRONTEND=noninteractive bash /work/steps.sh
'
printf '\nThe runbook works on %s.\n' "$image"
