#!/usr/bin/env bash
# Track Filter 1.0.1 by CarterWilliamson08 (no licence found; the source is public). The folder holds the unpacked release,
# mxb-track-filter.zip from https://github.com/CarterWilliamson08/mxb-track-filter/releases/tag/v1.0.1, and the zip itself. Second
# argument: a checkout of that repository at 2ea5b283fd3fb3641c20b9e1946ce419c6589bf9. MGW: a folder with the MinGW-Builds
# compiler (rebuild.sh says which).
. "$(dirname "$0")/../ev.sh"
MGW="$(cd "${MGW:?a folder with the unpacked compiler}" && pwd)"; export MGW OUT
ev files "find . -type f | sort | xargs -d '\n' sha256sum; echo '== the same files in the source'; cd \$SRC && sha256sum Install.bat Uninstall.bat install.ps1 README.md"
ev rebuild "\$OUT/rebuild.sh \$SRC \$MGW trackfilter.dlo"
ev imports "iat.py trackfilter.dlo | sort -u"
ev signature "osslsigncode verify -in trackfilter.dlo 2>&1 | grep -iE 'signature|Succeeded|Failed'"
ev calls "cd \$SRC/src && grep -nE 'GetAsyncKeyState|XInput|socket|WinHttp|InternetOpen|CreateProcess|ShellExecute|SetUnhandledExceptionFilter|AddVectored|RegOpen|RegSet|DeleteFile|CopyFile|MoveFile|_wfopen|CreateFileW|FindFirstFile|VirtualProtect|memcmp|CreateThread' plugin.cpp categories.cpp log.cpp hook.cpp"
ev history "cd \$SRC && git log --format='%ad %s' --date=short; git ls-files | grep -iE 'licen[cs]e|workflows'; head -6 third_party/hde/hde64.c; echo '== names in the README'; grep -nciE 'hde|patkov|credit' README.md"
ev money "cat README.md install.ps1 *.bat | grep -niE 'patreon|paypal|ko-?fi|donat|premium|buymeacoffee'; strings -n 6 trackfilter.dlo | grep -iE 'https?://|patreon|paypal|donat' | sort -u"
