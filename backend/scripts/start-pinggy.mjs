import { spawn } from 'node:child_process';
import dotenv from 'dotenv';

dotenv.config();

const port = process.env.PORT || '4000';
const discoveryUrl = process.env.TUNNEL_DISCOVERY_URL || '';

console.log(`Starting Pinggy tunnel for http://localhost:${port}...`);
if (discoveryUrl) {
  console.log(`Auto-discovery enabled: ${discoveryUrl}`);
}

const ssh = spawn(
  'ssh',
  [
    '-p',
    '443',
    '-o',
    'StrictHostKeyChecking=no',
    '-o',
    'ServerAliveInterval=30',
    '-R0:localhost:' + port,
    '-T',
    'a.pinggy.io',
  ],
  { stdio: ['ignore', 'pipe', 'pipe'] }
);

let published = false;
const urlRegex = /https:\/\/[a-zA-Z0-9.-]+\.pinggy\.link/;

async function handleChunk(chunk) {
  const text = chunk.toString();
  process.stdout.write(text);
  if (published || !discoveryUrl) return;

  const match = text.match(urlRegex);
  if (match) {
    published = true;
    const tunnelUrl = match[0];
    try {
      const res = await fetch(discoveryUrl, {
        method: 'POST',
        body: tunnelUrl,
        headers: { 'Title': 'CodeRecall Tunnel' },
      });
      if (res.ok) {
        console.log(`\n[CodeRecall] Published tunnel URL (${tunnelUrl}) to app auto-discovery.`);
      } else {
        console.warn(`\n[CodeRecall] Failed to publish tunnel URL (HTTP ${res.status}).`);
      }
    } catch (err) {
      console.warn(`\n[CodeRecall] Could not publish tunnel URL: ${err.message}`);
    }
  }
}

ssh.stdout.on('data', handleChunk);
ssh.stderr.on('data', handleChunk);
ssh.on('exit', (code) => {
  process.exit(code ?? 0);
});
