#!/usr/bin/env bash
# Baffle 0.4.0 by viik2k (GPL-3.0-or-later; source at tag v0.4.0, commit c83dd36d09920b116f8ee139da91b160013f8caa). The folder
# holds the files of the GitHub release (https://github.com/viik2k/Baffle/releases/tag/v0.4.0). This script unpacks, without
# running anything, the Windows installer with 7-Zip into nsis/ and the AppImage's file system with unsquashfs into app/. Needs
# the source checkout, 7-Zip (7z), squashfs-tools, GNU binutils, file, and Python with cryptography, pefile and brotli. The
# mods-sites command asks the sites as they are when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
[ -n "$SRC" ] || { echo "give the source checkout too" >&2; exit 2; }
export I=Baffle_0.4.0_x64-setup.exe A=Baffle_0.4.0_amd64.AppImage OUT; export B=app/usr/bin/baffle
(cd "${R:?}" && rm -rf "${R:?}/nsis" "${R:?}/app" && 7z x -y -onsis "$I" > /dev/null \
  && unsquashfs -q -n -no-xattrs -d app -o "$(python3 -I -c "import struct;b=open('$A','rb').read(64);print(struct.unpack_from('<Q',b,40)[0]+struct.unpack_from('<H',b,58)[0]*struct.unpack_from('<H',b,60)[0])")" "$A" > /dev/null)
ev files "sha256sum \"\$I\" \"\$A\" *.desktop *.sh *.json *.sig \$B nsis/baffle.exe nsis/*/*.dll; echo '== the source'; git -C \"\$SRC\" log -1 --format='%H%n%cI%n%s'; git -C \"\$SRC\" tag --points-at HEAD"
# Every program file: the two apps, the installer's plugins, and the libraries the AppImage carries (none in the repository).
ev programs "file \"\$I\" \"\$A\" nsis/baffle.exe nsis/*/*.dll \$B | sed -E 's/, BuildID.*//'; echo '== program files in the source'; git -C \"\$SRC\" ls-files -z | (cd \"\$SRC\" && xargs -0 file) | grep -E 'PE32|ELF|Mach-O|archive' || echo none; echo '== libraries and helpers in the AppImage'; find app -type f -exec file {} + | grep ELF | cut -d: -f1 | sort | sed 's#^app/##'"
ev appimage-packages "ls app/usr/share/doc | tr '\\n' ' '; echo; find app/usr/share/doc -name copyright | wc -l"
ev signature "for f in \"\$I\" nsis/baffle.exe; do echo \"\$f\"; objdump -p \"\$f\" | grep -E 'file format|Security Directory'; done; echo '== the AppImage: size of its signature sections, and whether they hold anything'; for s in .sha256_sig .sig_key; do objdump -h \"\$A\" | grep -E \" \$s \"; objcopy -O binary --only-section=\$s \"\$A\" /dev/stdout 2>/dev/null | tr -d '\\0' | wc -c; done"
# The update signatures, checked with the public key in the source (they are what its updater checks).
ev update-signature "K=\$(python3 -I -c \"import json,base64;print(base64.b64decode(json.load(open('\$SRC/tauri.conf.json'))['plugins']['updater']['pubkey']).decode().splitlines()[1])\"); for f in \"\$I\" \"\$A\"; do base64 -d \"\$f.sig\" > \"\$W/s\"; echo \"== \$f\"; minisig.py \"\$K\" \"\$f\" \"\$W/s\"; done; cat latest.json; echo"
ev privileges "privileges.py \"\$I\" \$B"
# Tie to the source: the two Steam Deck files are the source's; the page code both programs carry; where they were built.
ev same-as-source "sha256sum *.desktop *.sh; (cd \"\$SRC/steam-deck\" && sha256sum *); python3 -I \"\$OUT/embedded.py\" nsis/baffle.exe \$B \"\$SRC/ui\""
ev build-paths "for f in nsis/baffle.exe \$B; do echo \"== \$f\"; strings -n 8 \"\$f\" | grep -oE '(C:.Users.[a-z]+|/home/[a-z]+)[/\\\\]\\.cargo' | sort | uniq -c; done; echo '== compiler'; readelf -p .comment \$B"
# The WebView2 step in the installer's script, and its download plugin: NSIS's own, which has no TLS (it links only WSOCK32).
ev webview2 "python3 -I \"\$OUT/nsishdr.py\" \"\$I\" 'WebView2|Webview2|fwlink|EdgeUpdate|/install'; echo '== NSISdl.dll'; objdump -p nsis/*/NSISdl.dll | grep 'DLL Name'; strings nsis/*/NSISdl.dll | grep -E 'HTTP/|http'"
ev addresses "grep -rnoE 'https?://[A-Za-z0-9./?=_%:{}\$-]+' \"\$SRC/src\" \"\$SRC/ui/app.js\" \"\$SRC/ui/index.html\" \"\$SRC/tauri.conf.json\" \"\$SRC/steam-deck\" | sed \"s#\$SRC/##\" | sort -u"
# Everything in its code that opens a connection or listens.
ev network "cd \"\$SRC\" && grep -nE 'TcpListener|TcpStream::connect|UdpSocket::bind|\\.updater\\(\\)|reqwest|fetch\\(|XMLHttpRequest|WebSocket|sendBeacon|curl ' -r src ui/app.js steam-deck | grep -v 'tests.rs'"
# Not in its code: registry, start-up entries, keyboard hooks, other processes' memory, code from text, decryption, money.
ev absent "cd \"\$SRC\" && grep -rnEi 'winreg|RegSetValue|CurrentVersion.Run|autostart|SetWindowsHook|SendInput|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|eval\\(|new Function\\(|decrypt|password|paypal|ko-?fi|patreon|donat|stripe|premium' src ui/app.js ui/index.html tauri.conf.json capabilities steam-deck | grep -v 'tests.rs'; echo '(end of list)'"
ev programs-started "cd \"\$SRC\" && grep -rnE 'Command::new|system_command\\(|open_url|open_path|reveal_item|launch\\(' src | grep -v 'tests.rs'"
# How the trash library it uses (5.4.2, from crates.io) puts a file in the Recycle Bin: only there, or it fails.
ev trash-crate "curl -fsSL -A mxb-facts-fetch/1.0 https://static.crates.io/crates/trash/trash-5.4.2.crate -o \"\$W/t\"; sha256sum < \"\$W/t\"; grep -A3 'name = \"trash\"' \"\$SRC/Cargo.lock\"; tar xzf \"\$W/t\" -C \"\$W\"; grep -n -A14 'Moves each item into the Recycle Bin' \"\$W/trash-5.4.2/src/windows.rs\""
ev licence "head -4 \"\$SRC/LICENSE\"; sha256sum < \"\$SRC/LICENSE\"; grep -n license \"\$SRC/Cargo.toml\" \"\$SRC/tauri.conf.json\" | sed \"s#\$SRC/##\""
ev thirdparty "sed -n '114,120p' \"\$SRC/README.md\"; echo '== fonts and their licences in the source'; ls \"\$SRC/ui/fonts\"; echo '== Rust packages pinned in Cargo.lock'; grep -c '^name = ' \"\$SRC/Cargo.lock\"; echo '== a list of their licences in the release or the source'; (find nsis app -not -path '*/share/doc/*' -type f; git -C \"\$SRC\" ls-files) | grep -iE 'licen|notice|third|credits' || echo none"
ev assets "assets.py \"\$I\""
ev history "git -C \"\$SRC\" log --reverse --format='%h %cs %s' | sed -n '1p;\$p'; git -C \"\$SRC\" rev-list --count HEAD; git -C \"\$SRC\" tag"
# No post on either mods site (their own search).
ev mods-sites "for s in mxb gpb; do echo \"== \$s-mods.com\"; curl -sSL -A mxb-facts-fetch/1.0 \"https://\$s-mods.com/wp-json/wp/v2/posts?search=baffle&per_page=20&_fields=link\"; echo; done"
