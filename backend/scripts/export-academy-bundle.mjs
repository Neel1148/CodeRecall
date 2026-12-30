import { mkdir, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { ACADEMY_COURSES } from '../src/data/academy/index.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const outDir = path.resolve(__dirname, '../../assets/academy');
await mkdir(outDir, { recursive: true });

const payload = {
  version: 1,
  generatedAt: new Date().toISOString(),
  courses: ACADEMY_COURSES,
};

await writeFile(
  path.join(outDir, 'courses_bundle.json'),
  JSON.stringify(payload),
  'utf8'
);

const stats = ACADEMY_COURSES.map((c) => `${c.slug}: ${c.totalModules} modules, ${c.totalLessons} lessons`);
console.log('Exported courses_bundle.json ->', stats.join(' | '));
