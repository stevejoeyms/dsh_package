import fs from 'node:fs';

// Patch a DSH Desktop 0.2.2-rc.5 app.asar for portable use.
// This script depends on the exact archive layout (file offsets and sizes) of
// that release. Rebuild the offset table before using another DSH version.
const asar = process.argv[2];
if (!asar) throw new Error('usage: node patch-portable-asar.mjs <path-to-app.asar>');

const EXPECTED_SIZE = 209083007;
const HEADER_SIZE = 5671400;
const DATA_START = 8 + HEADER_SIZE;
const PKG = { offset: 203363136, size: 881 };
const MAIN = { offset: 201569178, size: 848505 };

const stat = fs.statSync(asar);
if (stat.size !== EXPECTED_SIZE) {
  throw new Error('unexpected app.asar size ' + stat.size + ' (expected ' + EXPECTED_SIZE + ' for DSH 0.2.2-rc.5)');
}

const fd = fs.openSync(asar, 'r+');
try {
  const pkg = Buffer.alloc(PKG.size);
  fs.readSync(fd, pkg, 0, PKG.size, DATA_START + PKG.offset);
  const pkgText = pkg.toString('utf8');
  if (pkgText.includes('@deepseek-ai/dshportable')) {
    console.log('already patched:', asar);
    process.exit(0);
  }
  const oldName = '@deepseek-ai/dsh-desktop';
  const newName = '@deepseek-ai/dshportable';
  if (!pkgText.includes(oldName)) throw new Error('application identity marker not found');
  const newPkg = Buffer.from(pkgText.replace(oldName, newName), 'utf8');
  if (newPkg.length !== PKG.size) throw new Error('package.json replacement changed length');
  fs.writeSync(fd, newPkg, 0, newPkg.length, DATA_START + PKG.offset);

  const buf = Buffer.alloc(MAIN.size);
  fs.readSync(fd, buf, 0, MAIN.size, DATA_START + MAIN.offset);
  const text = buf.toString('utf8');
  const marker = '/**\n* Resolve one platform-safe export filename.';
  const idx = text.indexOf(marker);
  if (idx < 0) throw new Error('main.js patch site not found');
  const end = text.indexOf('*/', idx);
  const comment = text.slice(idx, end + 2);
  const code = 'if(process.env.DSH_DESKTOP_USER_DATA)app.setPath("userData",process.env.DSH_DESKTOP_USER_DATA);';
  const blockLen = Buffer.byteLength(comment);
  if (blockLen < Buffer.byteLength(code) + 1) throw new Error('main.js patch site is too small');
  const replacement = code + ' '.repeat(blockLen - Buffer.byteLength(code) - 1) + '\n';
  if (Buffer.byteLength(replacement) !== blockLen) throw new Error('main.js replacement length mismatch');
  const out = Buffer.from(text.slice(0, idx) + replacement + text.slice(idx + comment.length), 'utf8');
  if (out.length !== MAIN.size) throw new Error('main.js replacement changed buffer size');
  fs.writeSync(fd, out, 0, out.length, DATA_START + MAIN.offset);
  console.log('patched:', asar);
} finally {
  fs.closeSync(fd);
}
