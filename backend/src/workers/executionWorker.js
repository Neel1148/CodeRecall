import { execFile } from 'node:child_process';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { promisify } from 'node:util';

const execFileAsync = promisify(execFile);

const WORKER_TIMEOUT_MS = 5000;
const MAX_OUTPUT_BYTES = 128 * 1024;

const SANDBOX_HARNESS = `
// Lightweight in-memory Express + MongoDB sandbox harness (no network sockets, no secrets).
export function createSandboxExpress() {
  const routes = [];
  return {
    get(path, handler) { routes.push({ method: 'GET', path, handler }); },
    post(path, handler) { routes.push({ method: 'POST', path, handler }); },
    async simulate(method, path, body = {}) {
      const match = routes.find((r) => r.method === method && r.path === path);
      if (!match) return { status: 404, body: { error: 'Not found' } };
      let status = 200;
      let payload = null;
      const req = { method, path, body };
      const res = {
        status(code) { status = code; return this; },
        json(data) { payload = data; return this; },
      };
      await match.handler(req, res);
      return { status, body: payload };
    },
  };
}

export function createSandboxMongo() {
  const collections = new Map();
  return {
    collection(name) {
      if (!collections.has(name)) collections.set(name, []);
      const docs = collections.get(name);
      return {
        async insertOne(doc) {
          const item = { _id: String(docs.length + 1), ...doc };
          docs.push(item);
          return { insertedId: item._id };
        },
        async find(query = {}) {
          return docs.filter((d) =>
            Object.entries(query).every(([k, v]) => d[k] === v)
          );
        },
      };
    },
  };
}
`;

/**
 * Runs user Dart/Flutter/Node/Express/MongoDB code in a separate process/container
 * with temp directory cleanup, timeout, stripped env, and output caps.
 */
export async function runIsolatedJob({ language, code }) {
  const tempDir = await mkdtemp(path.join(os.tmpdir(), 'coderecall-job-'));
  try {
    if (language === 'dart' || language === 'flutter_web') {
      const filePath = path.join(tempDir, 'main.dart');
      await writeFile(filePath, code || '', 'utf8');

      if (process.env.USE_DOCKER_WORKER === 'true') {
        const { stdout, stderr } = await execFileAsync(
          'docker',
          [
            'run',
            '--rm',
            '--network=none',
            '--cpus=0.5',
            '--memory=256m',
            '--pids-limit=64',
            '-v',
            `${tempDir}:/workspace:ro`,
            'coderecall-worker',
            'dart',
            'analyze',
            '/workspace/main.dart',
          ],
          { timeout: WORKER_TIMEOUT_MS, maxBuffer: MAX_OUTPUT_BYTES }
        );
        return { status: 'completed', stdout, stderr, exitCode: 0 };
      }

      try {
        const { stdout, stderr } = await execFileAsync(
          'dart',
          ['analyze', filePath],
          { timeout: WORKER_TIMEOUT_MS, maxBuffer: MAX_OUTPUT_BYTES, env: {} }
        );
        return { status: 'completed', stdout, stderr, exitCode: 0 };
      } catch (err) {
        return {
          status: 'completed',
          stdout: err.stdout || '',
          stderr: err.stderr || err.message || 'Analysis failed',
          exitCode: typeof err.code === 'number' ? err.code : 1,
        };
      }
    }

    if (
      language === 'node' ||
      language === 'express' ||
      language === 'mongodb'
    ) {
      await writeFile(
        path.join(tempDir, 'sandbox_harness.mjs'),
        SANDBOX_HARNESS,
        'utf8'
      );
      const entryPath = path.join(tempDir, 'index.mjs');
      const preamble =
        "import { createSandboxExpress, createSandboxMongo } from './sandbox_harness.mjs';\n" +
        'const express = createSandboxExpress;\n' +
        'const db = createSandboxMongo();\n';
      await writeFile(entryPath, preamble + (code || ''), 'utf8');

      try {
        const { stdout, stderr } = await execFileAsync(
          process.execPath,
          [entryPath],
          {
            cwd: tempDir,
            timeout: WORKER_TIMEOUT_MS,
            maxBuffer: MAX_OUTPUT_BYTES,
            env: { NODE_ENV: 'sandbox' },
          }
        );
        return { status: 'completed', stdout, stderr, exitCode: 0 };
      } catch (err) {
        return {
          status: 'completed',
          stdout: err.stdout || '',
          stderr: err.stderr || err.message || 'Execution failed',
          exitCode: typeof err.code === 'number' ? err.code : 1,
        };
      }
    }

    return {
      status: 'failed',
      stdout: '',
      stderr: `Unsupported execution language: ${language}`,
      exitCode: 1,
    };
  } finally {
    await rm(tempDir, { recursive: true, force: true }).catch(() => {});
  }
}
