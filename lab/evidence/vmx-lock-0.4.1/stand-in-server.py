#!/usr/bin/env python3
# A stand-in for lock.mxbikes-shop.com, for a run in the sandbox, which has no network (lab/real-game/run.sh --server): the
# plugin's settings file (docs/) names it as the server. It answers on TCP 127.0.0.1:47811 and logs what the plugin sends: the
# request line, each header (the value of the plugin's own X-Vmx-Key, the same for everyone, isn't shown) and the body. It names
# 0.4.2 as the newest version, accepts the swap-sharing WebSocket and answers every other request with 404.
import base64, hashlib, socketserver, struct, time
t0 = time.time()
def log(*a): print(f'{time.time() - t0:7.2f}', *a, flush=True)
class H(socketserver.StreamRequestHandler):
    def handle(self):
        line = self.rfile.readline().decode('latin-1').strip(); log('REQUEST', line); h = {}
        while True:
            l = self.rfile.readline().decode('latin-1').strip()
            if not l: break
            k, v = l.split(':', 1); h[k.lower()] = v.strip()
            log('  header', k + ':', '(the same in every copy of the plugin, not shown)' if k.lower() == 'x-vmx-key' else v.strip())
        body = self.rfile.read(int(h.get('content-length', 0)))
        if body: log('  body', body.decode('utf-8', 'replace'))
        if h.get('upgrade', '').lower() == 'websocket': return self.ws(h)
        ok = ' /v1/plugin/latest ' in line; out = b'{"version":"0.4.2"}' if ok else b'{}'
        self.wfile.write(f'HTTP/1.1 {"200 OK" if ok else "404 Not Found"}\r\nContent-Type: application/json\r\nContent-Length: {len(out)}\r\nConnection: close\r\n\r\n'.encode() + out)
    def ws(self, h):
        key = base64.b64encode(hashlib.sha1((h['sec-websocket-key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').encode()).digest()).decode()
        self.wfile.write(f'HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: {key}\r\n\r\n'.encode())
        seen = {}
        while True:
            b = self.rfile.read(2)
            if len(b) < 2: return log('websocket closed')
            n = b[1] & 127
            if n == 126: n = struct.unpack('>H', self.rfile.read(2))[0]
            m = self.rfile.read(4); d = bytes(c ^ m[i % 4] for i, c in enumerate(self.rfile.read(n))); op = b[0] & 15
            t = f'opcode {op}: {d.decode("utf-8", "replace")}'; seen[t] = seen.get(t, 0) + 1
            if seen[t] <= 2: log('  websocket message,', t)
            if d == b'ping': self.wfile.write(b'\x81\x04pong')
            if op == 8: return log('websocket closed by the plugin')
class S(socketserver.ThreadingTCPServer): allow_reuse_address = daemon_threads = True
log('listening on TCP 127.0.0.1:47811'); S(('127.0.0.1', 47811), H).serve_forever()
