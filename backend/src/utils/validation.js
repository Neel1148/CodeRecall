const MAX_FILE_BYTES = 256 * 1024; // 256 KB per file
const MAX_FILES_PER_SYNC = 20;
const SAFE_PATH_REGEX = /^[a-zA-Z0-9._-]+(\/[a-zA-Z0-9._-]+)*$/;

export function validateProjectFiles(files) {
  if (!Array.isArray(files)) {
    return { ok: false, error: 'files must be an array' };
  }
  if (files.length > MAX_FILES_PER_SYNC) {
    return { ok: false, error: `Maximum ${MAX_FILES_PER_SYNC} files allowed` };
  }

  const normalized = [];
  for (const file of files) {
    if (!file || typeof file.path !== 'string') {
      return { ok: false, error: 'Each file must include a valid path' };
    }
    const cleanPath = file.path.trim();
    if (
      !cleanPath ||
      cleanPath.includes('..') ||
      cleanPath.startsWith('/') ||
      !SAFE_PATH_REGEX.test(cleanPath)
    ) {
      return { ok: false, error: `Invalid file path: ${cleanPath}` };
    }
    const content = typeof file.content === 'string' ? file.content : '';
    if (Buffer.byteLength(content, 'utf8') > MAX_FILE_BYTES) {
      return {
        ok: false,
        error: `File "${cleanPath}" exceeds ${MAX_FILE_BYTES} bytes limit`,
      };
    }
    normalized.push({ path: cleanPath, content });
  }

  return { ok: true, files: normalized };
}
