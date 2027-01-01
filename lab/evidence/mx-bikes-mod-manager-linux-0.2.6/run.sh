#!/usr/bin/env bash
# MX Bikes Mod Manager (Linux) 0.2.6 by ViliHun609 (MIT). The folder holds the four files of
# https://github.com/ViliHun609/MX-Bikes-Mod-manager-for-linux/releases/tag/v0.2.6 and, in app/, what the AppImage unpacks to
# (--appimage-extract). Second argument: a checkout of that repository at c52adefcbdd8d8857338fed6cc553fcc005f3bd3. DOTNET: a folder
# with the .NET SDK 11.0.100.
. "$(dirname "$0")/../ev.sh"
DOTNET="$(cd "${DOTNET:?the .NET SDK 11.0.100}" && pwd)"; export DOTNET OUT
ev files "sha256sum *.*; echo '== SHA256SUMS'; cat SHA256SUMS; echo '== in the tar.gz'; mkdir -p \$W/t; tar xzf *.tar.gz -C \$W/t; cd \$W/t; find . -type f | sort | xargs sha256sum"
ev rebuild "\$OUT/rebuild.sh \$SRC \$PWD/app \$DOTNET"
ev connects "cd \$SRC/src && grep -rnE 'https?://[a-z]|GetStringAsync\\(|GetAsync\\(|DownloadAsync\\(|HttpClient|TcpListener|HttpListener|Socket\\(' --include='*.cs' . | grep -v 'schemas\\|xmlns\\|github.com/avaloniaui' | cut -c1-190"
ev starts "cd \$SRC/src && grep -rnE -A4 'new ProcessStartInfo' --include='*.cs' . | grep -E 'ProcessStartInfo|FileName|ArgumentList|\"' | cut -c1-170"
ev writes "cd \$SRC/src && grep -rnE 'File\\.(Write|Create|Copy|Move|Delete)|Directory\\.(Move|Delete)' --include='*.cs' . | cut -c1-170"
ev money "cd \$SRC && grep -rniE 'patreon|paypal|ko-?fi|donat|premium|buymeacoffee' README.md INSTALL.md src --include='*.md' --include='*.cs' --include='*.axaml' | cut -c1-160"
ev history "cd \$SRC && git log --format='%ad' --date=short | sort | uniq -c; git log --format='%h %s' | head -5; find . -name packages.lock.json -o -name global.json; grep -rn 'PackageReference' src --include=*.csproj"
ev natives "ls app/usr/bin | grep -iE '\\.so|Inter|Skia|Harf'; echo '== named in the notices'; grep -oiE 'skia|harfbuzz|inter\\b' \$SRC/THIRD-PARTY-NOTICES.md | sort | uniq -c"
