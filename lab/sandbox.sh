#!/bin/bash
# usage: sandbox.sh --rw <dir> [--rw <dir>]... [--ro <dir>]... [--file <src> <dest>]... [--env NAME=value]... -- <command> [args...]
# Runs a command (a tool under test, under Wine) in a sandbox made with bubblewrap: no network, its own process, IPC
# and host-name namespaces, an empty environment, and a file system that holds only the system (/usr, /etc and the
# library folders, read-only), an empty /tmp, /home, /root and /mnt, and the folders named here, each at its own path.
# Wine's Z: drive maps to /, so a Windows program sees only this view: not the repositories, the project files, the
# session's memory or keys, nor any variable of the session's environment (tokens and cloud keys live there).
# Evaluated: plain `unshare -n` (the earlier setup) cuts the network but leaves every file and variable visible;
# firejail isn't packaged here; a VM isn't available in a cloud session. bubblewrap is Debian's own package (bubblewrap).
set -euo pipefail
# Evidence must never come from an unsandboxed run, so a missing bubblewrap stops here (setup.sh installs it).
command -v bwrap >/dev/null || { echo "sandbox.sh: bubblewrap (bwrap) is missing; run lab/plugin-test-host/setup.sh" >&2; exit 3; }
args=(--unshare-all --die-with-parent --new-session --clearenv
  --ro-bind /usr /usr --ro-bind /etc /etc
  --tmpfs /tmp --tmpfs /home --tmpfs /root --tmpfs /mnt --tmpfs /run --dir /run/user/0 --chmod 0700 /run/user/0
  --proc /proc --dev /dev
  --setenv PATH /usr/local/bin:/usr/bin:/bin --setenv HOME /root --setenv LANG C.UTF-8 --setenv XDG_RUNTIME_DIR /run/user/0)
for l in /bin /sbin /lib /lib64 /lib32; do [ -e $l ] && args+=(--ro-bind "$l" "$l"); done
# The pinned Wine (plugin-test-host/setup.sh, step 1b) comes first on the PATH, unless LAB_WINE=system asks for Ubuntu's.
W="$(cd "$(dirname "$0")" && pwd)/plugin-test-host/build/wine"
if [ "${LAB_WINE:-}" != system ] && [ -f "$W/.ok" ]; then
  args+=(--ro-bind "$W" "$W" --setenv PATH "$W/root/opt/wine-devel/bin:/usr/local/bin:/usr/bin:/bin")
fi
# Settings in /etc that name the session's own accounts or credentials are hidden.
for f in /etc/gitconfig /etc/environment /etc/credstore /etc/credstore.encrypted /etc/pip.conf; do
  [ -e "$f" ] || continue
  if [ -d "$f" ]; then args+=(--tmpfs "$f"); else args+=(--ro-bind /dev/null "$f"); fi
done
while [ $# -gt 0 ]; do
  case $1 in
    --rw) d=$(cd "$2" && pwd); args+=(--bind "$d" "$d"); shift 2;;
    --ro) d=$(cd "$2" && pwd); args+=(--ro-bind "$d" "$d"); shift 2;;
    --file) args+=(--ro-bind "$(cd "$(dirname "$2")" && pwd)/$(basename "$2")" "$3"); shift 3;;
    --env) args+=(--setenv "${2%%=*}" "${2#*=}"); shift 2;;
    --) shift; break;;
    *) echo "sandbox.sh: unknown option $1" >&2; exit 2;;
  esac
done
exec bwrap "${args[@]}" -- "$@"
