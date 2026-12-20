// Runs the release's own project-sync code (replaceZipEntries and the CRC helpers, cut from main.js) on a small .mxb made
// here, once without and once with an edited heightmap, and prints what each call returns or throws. Nothing else of the
// app runs. usage: node rawsync.js <main.js>
const fs = require('node:fs'), zlib = require('node:zlib'), vm = require('node:vm');
const src = fs.readFileSync(process.argv[2], 'utf8').split('\n');
const code = src.slice(143, 220).join('\n');  // lines 144-220: crcTable, crc32, replaceZipEntries
const ctx = { Buffer, zlib, Uint32Array, Map, Number, JSON, Math, Error }; vm.createContext(ctx);
vm.runInContext(code + '\nthis.replaceZipEntries = replaceZipEntries; this.crc32 = crc32;', ctx);
function zip(entries) {  // stored entries
  const locals = [], centrals = []; let off = 0;
  for (const [name, data] of entries) {
    const n = Buffer.from(name), crc = ctx.crc32(data), l = Buffer.alloc(30 + n.length);
    l.writeUInt32LE(0x04034b50, 0); l.writeUInt16LE(20, 4); l.writeUInt32LE(crc, 14); l.writeUInt32LE(data.length, 18); l.writeUInt32LE(data.length, 22); l.writeUInt16LE(n.length, 26); n.copy(l, 30);
    const c = Buffer.alloc(46 + n.length); c.writeUInt32LE(0x02014b50, 0); c.writeUInt16LE(20, 4); c.writeUInt16LE(20, 6); c.writeUInt32LE(crc, 16); c.writeUInt32LE(data.length, 20); c.writeUInt32LE(data.length, 24); c.writeUInt16LE(n.length, 28); c.writeUInt32LE(off, 42); n.copy(c, 46);
    locals.push(l, data); centrals.push(c); off += l.length + data.length;
  }
  const cd = Buffer.concat(centrals), e = Buffer.alloc(22); e.writeUInt32LE(0x06054b50, 0); e.writeUInt16LE(entries.length, 8); e.writeUInt16LE(entries.length, 10); e.writeUInt32LE(cd.length, 12); e.writeUInt32LE(off, 16);
  return Buffer.concat([...locals, cd, e]);
}
const project = { Info: { TrackId: 'test' }, Width: 2, Depth: 2, Layouts: [], Paths: [] };
const mxb = zip([['project.json', Buffer.from(JSON.stringify(project))], ['base.raw', Buffer.alloc(8)]]);
const edited = JSON.stringify({ ...project, Layouts: [{}] });
for (const [label, raw] of [['without a heightmap', null], ['with an edited heightmap', new Uint8Array(8).fill(1)]]) {
  try { const r = ctx.replaceZipEntries(mxb, edited, 'test', raw); console.log(label + ': returns a new archive of ' + r.archive.length + ' bytes, heightmap entry ' + r.rawEntryName); }
  catch (e) { console.log(label + ': throws ' + e.name + ': ' + e.message); }
}
