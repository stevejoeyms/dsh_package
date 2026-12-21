import { existsSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const root = resolve(import.meta.dirname, '..');
const cliPath = join(
  root,
  'app',
  'resources',
  'app-unpacked',
  'dsh',
  'node_modules',
  '@deepseek-ai',
  'dsh-desktop-host',
  'lib',
  'cli.js',
);

if (!existsSync(cliPath)) {
  console.error(`[dsh-web] Unpacked runtime not found: ${cliPath}`);
  console.error('[dsh-web] Run setup-web.cmd (or setup.ps1 -Web) first.');
  process.exit(1);
}

const supportDir = join(root, 'app', 'resources', 'runtime');
const { runDesktopCli } = await import(pathToFileURL(cliPath).href);
await runDesktopCli(supportDir);
