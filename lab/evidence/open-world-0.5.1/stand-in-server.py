#!/usr/bin/env python3
# A stand-in for Open World's server, for a run in the sandbox, which has no network (lab/real-game/run.sh --server): it speaks
# the plugin's protocol, as the file its own web page loads describes it (/shared/protocol.mjs, read on 30 Dec 2026), on UDP
# 127.0.0.1:47800, lets the plugin join, adds one made-up rider that rides 40 m beside where you joined, and logs what the
# plugin sends: each message's type and size, every field of the join, what the reliable messages carry, and where your bike is.
# Nothing off the shelf speaks this protocol; Open World's own server isn't published.
import socket, struct, time, collections, math

NAMES = {1: 'HELLO', 2: 'JOIN', 3: 'STATE', 4: 'RELIABLE_C', 5: 'BYE_C', 6: 'VIEW', 7: 'VOICE_C'}
PARTS = {1: 'LOOK', 2: 'SAY', 3: 'HEAR', 4: 'MARK', 5: 'RACE'}
t0 = time.time(); ms = lambda: int((time.time() - t0) * 1000) + 100000
def log(*a): print(f'{time.time() - t0:7.2f}', *a, flush=True)
head = lambda t: b'OW\x01' + bytes([t])
s8 = lambda s: bytes([len(s.encode())]) + s.encode()
def part(what, b): return bytes([what]) + struct.pack('<H', len(b)) + b
def rs(b, i): n = b[i]; return b[i + 1:i + 1 + n].decode('utf-8', 'replace'), i + 1 + n
coord = lambda v: struct.pack('<I', max(0, min(0xffffff, round((v + 4096) * 1024))))[:3]
def pose_pos(p): return [int.from_bytes(p[3 * i:3 * i + 3], 'little') / 1024 - 4096 for i in range(3)]

s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(('127.0.0.1', 47800)); s.settimeout(0.05)
log('listening on UDP 127.0.0.1:47800')
KEY = b'KEYKEYKE'; peer = None; count = collections.Counter(); bytes_in = 0
snap = 0; ack_c = 0; rel = None; last_time = 0; last_at = 0.0; base = None; last_snap = 0.0; last_note = 0.0; last_pos = None; joined = 0.0
while True:
    try: b, a = s.recvfrom(2048)
    except TimeoutError: b = None
    if b and b[:2] == b'OW':
        t = b[3]; count[NAMES.get(t, t)] += 1; bytes_in += len(b)
        if t == 1:
            log(f'HELLO {len(b)} bytes; all zero after the 8-byte nonce: {not any(b[12:])}')
            s.sendto(head(65) + b[4:12] + b'COOKIE00', a)
        elif t == 2:
            kind, number = b[24], struct.unpack_from('<H', b, 25)[0]; i = 36; f = []
            for _ in range(5): v, i = rs(b, i); f.append(v)
            ver = rs(b, i)[0] if i < len(b) else ''
            log(f'JOIN {len(b)} bytes: kind {kind}, number {number}, colours {b[27:36].hex()}, world {f[0]!r}, track {f[1]!r}, name {f[2]!r}, bike {f[3]!r}, password {f[4]!r}, version {ver!r}')
            peer = a; joined = time.time(); snap = 0; ack_c = 0; base = None
            s.sendto(head(66) + b[4:12] + KEY + struct.pack('<HHBBI', 1, 40, 20, 20, ms()) + s8('test') + s8('Stand-in world') + s8(f[1]), a)
            rider = struct.pack('<HBH', 2, 0, 7) + b'\x1a\x6b\xf2' * 3 + s8('Stand-in rider') + s8(f[3])
            rel = [1, head(69) + struct.pack('<H', 1) + part(5, bytes([120])) + part(6, struct.pack('<H', 150)) + part(7, struct.pack('<H', 100)) + part(1, rider)]
        elif t == 3:
            seq, tm, _, _, ackr = struct.unpack_from('<HIHBH', b, 12); p = b[23:54]; last_time, last_at = tm, time.time()
            if rel and ackr == rel[0]: rel = None
            pos = pose_pos(p); vel = [v / 200 for v in struct.unpack_from('<3h', p, 15)]
            if base is None: base = (pos, p, time.time())
            if last_pos and math.dist(pos, last_pos) > 8: log(f'your bike JUMPED {math.dist(pos, last_pos):.0f} m, to {[round(v, 1) for v in pos]}, speed {math.hypot(*vel):.1f} m/s')
            last_pos = pos
            if time.time() - last_note > 2: last_note = time.time(); log(f'STATE {len(b)} bytes: position {[round(v, 1) for v in pos]}, speed {math.hypot(*vel):.1f} m/s, flags {p[30]}')
        elif t == 4:
            seq = struct.unpack_from('<H', b, 12)[0]; ack_c = seq; i = 14
            while i + 3 <= len(b):
                w, n = b[i], struct.unpack_from('<H', b, i + 1)[0]; log(f'RELIABLE_C part {PARTS.get(w, w)}: {b[i + 3:i + 3 + n]!r}'); i += 3 + n
        elif t == 5: log('BYE_C (left)'); peer = None
        elif t == 7:
            if count['VOICE_C'] in (1, 2) or b[14] & 1: log(f'VOICE_C {len(b)} bytes, last {b[14] & 1}')
    now = time.time()
    if peer and now - last_snap > 0.05:
        last_snap = now; snap = (snap + 1) & 0xffff; ent = b''
        if base:                                                    # the made-up rider: 40 m beside where you joined, rolling at 8 m/s, back and forth
            (x, y, z), p, at = base; k = (now - at) % 20; d, v = (8 * k, 8) if k < 10 else (8 * (20 - k), -8)
            q = bytearray(p); q[0:9] = coord(x + 40) + coord(y + 0.3) + coord(z + d); q[15:21] = struct.pack('<3h', 0, 0, v * 200); q[30] = 12
            ent = struct.pack('<HB', 2, 0) + bytes(q)
        s.sendto(head(68) + struct.pack('<HIIHHH', snap, ms(), last_time, int((now - last_at) * 1000) if last_at else 0xffff, ack_c, 2) + bytes([1 if ent else 0]) + ent, peer)
        if rel and now - joined > 0.2: s.sendto(rel[1], peer)
    if b is None and count and int(now) % 10 == 0 and now - last_note > 1: last_note = now; log('so far:', dict(count), bytes_in, 'bytes')
