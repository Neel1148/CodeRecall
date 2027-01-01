import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { execFileSync, spawn } from 'node:child_process';
import dotenv from 'dotenv';
import {
  getLanUrls,
  publishDiscoveryUrls,
  startAdbReverseWatcher,
} from '../src/utils/mobileConnectivity.js';

dotenv.config();

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const backendRoot = path.resolve(__dirname, '..');
const keyPath = path.join(backendRoot, '.pinggy_key');

const port = process.env.PORT || '4000';
const discoveryUrl = process.env.TUNNEL_DISCOVERY_URL || '';

const ANSI_RE = /\x1B(?:[@-Z\\-_]|\[[0-?]*[ -/]*[@-~])/g;
const PINGGY_URL_RE =
  /https:\/\/[a-zA-Z0-9.-]+\.(?:pinggy\.(?:link|net|io)|pinggy-free\.link)/gi;

function ensureSshKey() {
  if (fs.existsSync(keyPath)) return keyPath;
  console.log('[CodeRecall] Generating passwordless SSH key for Pinggy...');
  execFileSync('ssh-keygen', ['-t', 'ed25519', '-N', '', '-f', keyPath, '-q'], {
    stdio: 'inherit',
    windowsHide: true,
  });
  return keyPath;
}

function extractPinggyUrls(rawText) {
  const clean = rawText.replace(ANSI_RE, '');
  const matches = clean.match(PINGGY_URL_RE) || [];
  return [...new Set(matches)].filter(
    (u) => !u.toLowerCase().includes('dashboard.pinggy.io')
  );
}

async function isHealthy(url) {
  try {
    const res = await fetch(`${url}/health`, {
      signal: AbortSignal.timeout(5000),
    });
    return res.ok;
  } catch {
    return false;
  }
}

console.log(`Starting Pinggy tunnel for http://localhost:${port}...`);
if (discoveryUrl) {
  console.log(`Auto-discovery enabled: ${discoveryUrl}`);
}

const stopAdbWatcher = startAdbReverseWatcher(port);
let shuttingDown = false;
let currentChild = null;
let publishTimer = null;
let healthTimer = null;

function clearTimers() {
  if (publishTimer) {
    clearInterval(publishTimer);
    publishTimer = null;
  }
  if (healthTimer) {
    clearInterval(healthTimer);
    healthTimer = null;
  }
}

async function publishAll(urls) {
  if (!discoveryUrl) return;
  const lanUrls = getLanUrls(port);
  const all = [...lanUrls, ...urls];
  const ok = await publishDiscoveryUrls(discoveryUrl, all, {
    title: 'CodeRecall Tunnel',
  });
  if (ok) {
    console.log(
      `\n[CodeRecall] Published discovery URLs (${all.join(', ')}) to app auto-discovery.`
    );
  } else {
    console.warn('\n[CodeRecall] Failed to publish discovery URLs.');
  }
}

function startTunnel() {
  if (shuttingDown) return;
  ensureSshKey();
  clearTimers();

  const ssh = spawn(
    'ssh',
    [
      '-i',
      keyPath,
      '-p',
      '443',
      '-o',
      'IdentitiesOnly=yes',
      '-o',
      'BatchMode=yes',
      '-o',
      'StrictHostKeyChecking=no',
      '-o',
      'ConnectTimeout=10',
      '-o',
      'ServerAliveInterval=15',
      '-o',
      'ServerAliveCountMax=3',
      '-o',
      'ExitOnForwardFailure=yes',
      '-R0:localhost:' + port,
      '-T',
      'a.pinggy.io',
    ],
    { stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true }
  );
  currentChild = ssh;

  let buffer = '';
  let activeUrls = [];
  let publishScheduled = false;
  let publishedOnce = false;
  let consecutiveFailures = 0;

  function schedulePublish() {
    if (publishScheduled || activeUrls.length === 0) return;
    publishScheduled = true;
    setTimeout(async () => {
      publishScheduled = false;
      if (shuttingDown || currentChild !== ssh) return;
      publishedOnce = true;
      await publishAll(activeUrls);
    }, 500);
  }

  function handleChunk(chunk) {
    const text = chunk.toString();
    process.stdout.write(text);

    buffer = (buffer + text).slice(-4096);
    const found = extractPinggyUrls(buffer);
    let added = false;
    for (const url of found) {
      if (!activeUrls.includes(url)) {
        activeUrls.push(url);
        added = true;
      }
    }
    if (added && !publishedOnce) {
      schedulePublish();
    }
  }

  ssh.stdout.on('data', handleChunk);
  ssh.stderr.on('data', handleChunk);

  // Keep ntfy.sh populated (ntfy free tier drops messages after ~12h).
  publishTimer = setInterval(() => {
    if (activeUrls.length > 0) {
      void publishAll(activeUrls);
    }
  }, 25 * 60 * 1000);
  if (typeof publishTimer.unref === 'function') publishTimer.unref();

  // Detect expired Pinggy tunnels (free tier expires every 60 minutes) and reconnect.
  healthTimer = setInterval(async () => {
    if (shuttingDown || currentChild !== ssh || activeUrls.length === 0) return;
    const localUp = await isHealthy(`http://127.0.0.1:${port}`);
    if (!localUp) return;

    const checks = await Promise.all(activeUrls.map((u) => isHealthy(u)));
    if (checks.some(Boolean)) {
      consecutiveFailures = 0;
    } else {
      consecutiveFailures += 1;
      if (consecutiveFailures >= 2) {
        console.warn('\n[CodeRecall] Pinggy tunnel expired or unreachable; reconnecting...');
        ssh.kill();
      }
    }
  }, 60 * 1000);
  if (typeof healthTimer.unref === 'function') healthTimer.unref();

  ssh.on('exit', (code) => {
    clearTimers();
    if (shuttingDown) {
      process.exit(code ?? 0);
    }
    console.warn(`\n[CodeRecall] Pinggy tunnel exited (code ${code ?? 0}); restarting in 3s...`);
    setTimeout(startTunnel, 3000);
  });
}

function shutdown() {
  shuttingDown = true;
  clearTimers();
  stopAdbWatcher();
  if (currentChild) currentChild.kill();
  process.exit(0);
}

process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);

startTunnel();
