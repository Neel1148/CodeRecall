import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawn } from 'node:child_process';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const backendRoot = path.resolve(__dirname, '..');

const server = spawn(process.execPath, [path.join(backendRoot, 'src', 'server.js')], {
  cwd: backendRoot,
  stdio: 'inherit',
});

const tunnel = spawn(process.execPath, [path.join(backendRoot, 'scripts', 'start-pinggy.mjs')], {
  cwd: backendRoot,
  stdio: 'inherit',
});

function shutdown() {
  server.kill();
  tunnel.kill();
  process.exit(0);
}

process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);

server.on('exit', (code) => {
  tunnel.kill();
  process.exit(code ?? 1);
});
