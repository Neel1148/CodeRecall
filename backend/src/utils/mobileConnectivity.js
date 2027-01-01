import os from 'node:os';
import fs from 'node:fs';
import path from 'node:path';
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';

const execFileAsync = promisify(execFile);

const VIRTUAL_IFACE_RE = /vEthernet|WSL|Hyper-V|VirtualBox|VMware|Loopback|Bluetooth|Docker|utun|tun|tap/i;

/**
 * Returns private LAN IPv4 backend URLs (e.g. http://192.168.1.50:4000)
 * ordered with physical Wi-Fi / Ethernet interfaces first.
 */
export function getLanUrls(port) {
  const interfaces = os.networkInterfaces();
  const preferred = [];
  const fallback = [];

  for (const [name, addrs] of Object.entries(interfaces)) {
    if (!addrs) continue;
    const isVirtual = VIRTUAL_IFACE_RE.test(name);
    for (const info of addrs) {
      if (info.family !== 'IPv4' || info.internal) continue;
      if (info.address.startsWith('169.254.')) continue;
      const url = `http://${info.address}:${port}`;
      if (isVirtual) {
        fallback.push(url);
      } else {
        preferred.push(url);
      }
    }
  }

  return [...new Set(preferred.length > 0 ? preferred : fallback)];
}

/**
 * Publishes one or more candidate backend URLs to an ntfy discovery topic.
 */
export async function publishDiscoveryUrls(discoveryUrl, urls, { title = 'CodeRecall Backend' } = {}) {
  if (!discoveryUrl) return false;
  const list = (Array.isArray(urls) ? urls : [urls]).filter(Boolean);
  if (list.length === 0) return false;

  let anyOk = false;
  for (const url of list) {
    try {
      const res = await fetch(discoveryUrl, {
        method: 'POST',
        body: url,
        headers: { Title: title },
        signal: AbortSignal.timeout(5000),
      });
      if (res.ok) anyOk = true;
    } catch {
      // Best-effort discovery publish.
    }
  }
  return anyOk;
}

function findAdbExecutable() {
  if (process.platform === 'win32') {
    const localAppData = process.env.LOCALAPPDATA || '';
    const candidate = path.join(localAppData, 'Android', 'Sdk', 'platform-tools', 'adb.exe');
    if (localAppData && fs.existsSync(candidate)) return candidate;
  } else {
    const home = os.homedir();
    for (const rel of [
      ['Library', 'Android', 'sdk', 'platform-tools', 'adb'],
      ['Android', 'Sdk', 'platform-tools', 'adb'],
    ]) {
      const candidate = path.join(home, ...rel);
      if (fs.existsSync(candidate)) return candidate;
    }
  }
  return 'adb';
}

/**
 * Watches for USB-connected Android devices and automatically configures
 * `adb reverse tcp:<port> tcp:<port>` so localhost works over USB without manual setup.
 */
export function startAdbReverseWatcher(port, { intervalMs = 5000, logPrefix = '[CodeRecall]' } = {}) {
  const adbPath = findAdbExecutable();
  const configuredSerials = new Set();
  let stopped = false;
  let running = false;

  async function syncDevices() {
    if (stopped || running) return;
    running = true;
    try {
      const { stdout } = await execFileAsync(adbPath, ['devices'], {
        timeout: 3000,
        windowsHide: true,
      });

      const activeSerials = new Set();
      for (const rawLine of stdout.split(/\r?\n/)) {
        const line = rawLine.trim();
        if (!line || line.startsWith('List of devices')) continue;
        const parts = line.split(/\s+/);
        if (parts.length >= 2 && parts[1] === 'device') {
          activeSerials.add(parts[0]);
        }
      }

      for (const known of [...configuredSerials]) {
        if (!activeSerials.has(known)) {
          configuredSerials.delete(known);
        }
      }

      for (const serial of activeSerials) {
        if (serial.startsWith('emulator-')) continue;
        let hasReverse = false;
        try {
          const { stdout: revOut } = await execFileAsync(
            adbPath,
            ['-s', serial, 'reverse', '--list'],
            { timeout: 3000, windowsHide: true }
          );
          hasReverse = revOut.includes(`tcp:${port}`);
        } catch {
          hasReverse = false;
        }

        if (!hasReverse) {
          await execFileAsync(
            adbPath,
            ['-s', serial, 'reverse', `tcp:${port}`, `tcp:${port}`],
            { timeout: 3000, windowsHide: true }
          );
          if (!configuredSerials.has(serial)) {
            console.log(`${logPrefix} USB adb reverse enabled for ${serial} (tcp:${port}).`);
          }
        }
        configuredSerials.add(serial);
      }
    } catch {
      // Ignore when adb is unavailable or no devices are attached.
    } finally {
      running = false;
    }
  }

  void syncDevices();
  const timer = setInterval(() => void syncDevices(), intervalMs);
  if (typeof timer.unref === 'function') timer.unref();

  return () => {
    stopped = true;
    clearInterval(timer);
  };
}
