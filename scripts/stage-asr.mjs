import { pathToFileURL } from 'node:url';
import { resolve } from 'node:path';

const [source, inputs, root] = process.argv.slice(2);
const { createLocalAsrManager } = await import(pathToFileURL(resolve(source, 'local-asr.js')));
const options = { root, platform: 'win32', arch: 'x64', fetchFn: () => { throw Error('Offline build'); } };
const manager = createLocalAsrManager(options);
await manager.isReady();
manager.startDownload({ localPath: resolve(inputs) });
await manager.waitReady();
const fresh = createLocalAsrManager(options);
if (!await fresh.isReady()) throw Error(JSON.stringify(fresh.status()));
console.log('Verified offline SenseVoice', fresh.status().assetId);
