"""A stand-in for ezmracing.vercel.app, supabase.co and discord.com, for run.sh: an HTTPS server on 127.0.0.1:8443 that
writes each request (host, path, the headers that say something about the PC or the app, and what its pages report) to a log."""
import base64
import hashlib
import http.server
import pathlib
import ssl
import sys

log, cert, exe, mode = sys.argv[1:5]
EXE = pathlib.Path(exe).read_bytes()
SHA = base64.b64encode(hashlib.sha512(EXE if mode != "wrong-hash" else b"another file").digest()).decode()
FEED = f"version: 1.0.15\nfiles:\n  - url: EZM-Racing-Setup-1.0.15.exe\n    sha512: {SHA}\n    size: {len(EXE)}\npath: EZM-Racing-Setup-1.0.15.exe\nsha512: {SHA}\nreleaseDate: '2026-12-31T00:00:00.000Z'\n"
SEEN = """const r=t=>fetch('/report',{method:'POST',body:t});
(async()=>{let p=[];for(const n of ['geolocation','notifications','camera','microphone','clipboard-read'])try{p.push(n+'='+(await navigator.permissions.query({name:n})).state)}catch(e){p.push(n+'='+e.name)}
await r('page '+location.origin+': window.ezmDesktopApp='+window.ezmDesktopApp+', require='+typeof require+', process='+typeof process+', address bar shown='+(outerHeight-innerHeight>60)+', permissions '+p.join(' '));"""
HOME = SEEN + {
    "no-click": "setTimeout(()=>{const e=document.getElementById('ezm-desktop-update');r('update panel: '+(e&&!e.hidden?e.innerText.replace(/\\s+/g,' '):'hidden'))},9000);setTimeout(()=>location.href='https://wkquhmgddoiuutvjlbfn.supabase.co/auth/v1/authorize?provider=discord',14000)",
}.get(mode, "setTimeout(()=>{const b=document.querySelector('#ezm-desktop-update button');r('clicking: '+b.textContent);b.click()},9000);setTimeout(()=>{const e=document.getElementById('ezm-desktop-update');r('update panel 8 s after the click: '+(e&&!e.hidden?e.innerText.replace(/\\s+/g,' '):'hidden'))},17000)") + "})()"


class H(http.server.BaseHTTPRequestHandler):
    def say(self, extra=""):
        keep = "; ".join(f"{k}: {'<random UUID>' if k.lower() == 'x-user-staging-id' else v}" for k, v in self.headers.items() if k.lower() in ("user-agent", "x-user-staging-id", "cookie", "accept-language"))
        with open(log, "a") as f:
            f.write(f"{self.command} https://{self.headers.get('Host')}{self.path}" + (f"\n    {extra}" if extra else f"  [{keep}]") + "\n")

    def send(self, body, kind="text/html", code=200, **h):
        self.send_response(code)
        for k, v in {"Content-Type": kind, "Content-Length": str(len(body)), **h}.items():
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        self.say(self.rfile.read(int(self.headers["Content-Length"])).decode())
        self.send(b"ok")

    def do_GET(self):
        self.say()
        host = self.headers.get("Host", "")
        if self.path.startswith("/api/desktop-updates/latest.yml"):
            self.send(FEED.encode(), "text/yaml")
        elif self.path.endswith(".exe"):
            self.send(EXE, "application/octet-stream")
        elif "supabase" in host:
            self.send(b"", code=302, Location="https://discord.com/oauth2/authorize?client_id=1")
        elif "discord" in host:
            self.send(f"<title>Discord</title><h1>Stand-in for discord.com's sign-in page</h1><input type=password placeholder=Password><script>{SEEN}}})()</script>".encode())
        elif self.path == "/":
            self.send(f"<body style='background:#fff'><h1>Stand-in for ezmracing.vercel.app</h1><script>{HOME}</script>".encode())
        else:
            self.send(b"", code=404)

    def log_message(self, *a):
        pass


s = http.server.ThreadingHTTPServer(("127.0.0.1", 8443), H)
c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
c.load_cert_chain(cert)
s.socket = c.wrap_socket(s.socket, server_side=True)
s.serve_forever()
