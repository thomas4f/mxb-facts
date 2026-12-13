#!/usr/bin/env bash
# MXPulse Alpha 0.37.3 (v0.37.3-alpha). Its licence (LICENSE.md, "MXPulse Binary Distribution License") forbids reverse
# engineering and decompiling it, so this covers public facts only (rule 6): the release file's SHA-256 and type, the
# installer's code-signing entry, and the repository's tag, history, licence, README, changelog and support file. Nothing is
# run, installed, unpacked or disassembled.
# Run it with the folder that holds MXPulse_Setup.exe from
# https://github.com/daf0707pro-lgtm/MXPulse/releases/download/v0.37.3-alpha/MXPulse_Setup.exe, and a clone of
# https://github.com/daf0707pro-lgtm/MXPulse (git only). The page command fetches its mxb-mods.com page as it is when run;
# the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
T=22c1ac1bb08746d34bb28afd9014bc0146844d4a
ev files "sha256sum MXPulse_Setup.exe"
ev file "file MXPulse_Setup.exe"
# Code signing: the Security (certificate) directory entry of the installer's header (empty: not signed).
ev signature "objdump -p MXPulse_Setup.exe | grep -E 'file format|Security Directory'"
# The repository: the release tag and the commit it points to, every commit, and every file at the newest commit.
ev repo "git -C \$SRC ls-remote --tags origin; echo; git -C \$SRC log --format='%H %cs %s' origin/HEAD; echo; git -C \$SRC ls-tree -r --name-only origin/HEAD"
# The licence at the tag, with its SHA-256.
ev licence "git -C \$SRC show $T:LICENSE.md | sha256sum | cut -c1-64; git -C \$SRC show $T:LICENSE.md"
# The README and changelog at the newest commit (the README lines the card quotes are among them), and the checksum the
# changelog publishes for the installer.
ev readme "git -C \$SRC show origin/HEAD:README.md"
ev changelog "git -C \$SRC show origin/HEAD:CHANGELOG.md; echo; printf 'published checksum matches the file: '; grep -qi \"\$(sha256sum MXPulse_Setup.exe | cut -c1-64)\" <(git -C \$SRC show origin/HEAD:CHANGELOG.md) && echo yes || echo no"
ev support "git -C \$SRC show origin/HEAD:SUPPORT.md"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxpulse/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Description\$/,/^Mod Rating/p'"
# Where the latest-release download link (README, mxb-mods.com page) leads.
ev download "curl -sS -I https://github.com/daf0707pro-lgtm/MXPulse/releases/latest/download/MXPulse_Setup.exe | grep -iE '^(HTTP/[0-9.]+ 30|location)'"
