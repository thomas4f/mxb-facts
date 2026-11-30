$ git -C $SRC show 32b7c20b7a715924820177f475466799ffc8ca91:README.md | grep -nE 'Builds are unsigned|first launch|checks for new releases|Self-update|signature-verified|Paint sync\.|Off by default|anonymous|usage counters|install id|Paid add-ons|buying the licence|paid storefronts|buying still|Buy Me a Coffee|fetched at runtime|reads the server|FrostMod to|injects|Plugins\.'
59:Builds are unsigned, so Windows SmartScreen / macOS Gatekeeper will warn on
60:first launch — choose _Run anyway_ / right-click _Open_.
62:You only install once: the app checks for new releases on launch (and every 6
86:- **Shop** and **MXB Hub** — the two paid storefronts,
89:  account and install what it already owns, free items included; buying still
114:- **Paint sync.** MX Bikes transmits no custom content, so a grid of strangers is
116:  pulls back what everyone else published, on any server — it reads the server's
119:  sharing a paint is one stored object. Off by default; Settings → General turns
131:  rest. Each app contributes one anonymous bit and one word for why, on the same setting
132:  the usage counters use; the same numbers are public at
141:  no names and no install id; the control plane holds one back until distinct networks have
152:  anyone who turned the anonymous counters off — an answer carries the same install id, so
154:- **Live reload.** A debounced watcher on `<modsPath>/mods` signals FrostMod to
158:  FrostMod is a Windows program and so is the game it injects into, so the app
163:- **Plugins.** Paid add-ons load at runtime and contribute their own nav rows. A
168:  buying the licence, installing the bundle, updating it, and an **Open in Studio**
169:  button on Settings → Plugins. A manifest can ask for a row here instead
177:- **Self-update**: `tauri-plugin-updater` against the `latest.json` published with
178:  each release; signature-verified, installs on restart.
180:  [Buy Me a Coffee](https://buymeacoffee.com/). The names come from
181:  [`supporters.json`](supporters.json) on `main`, fetched at runtime and cached —
(exit 0)
