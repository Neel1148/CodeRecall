import express from 'express';
import { requireAuth } from '../middleware/auth.js';
import { validateProjectFiles } from '../utils/validation.js';

function parseOptionalDate(raw) {
  if (raw === undefined || raw === null || raw === '') {
    return { ok: true, date: null };
  }
  const parsed = new Date(raw);
  if (Number.isNaN(parsed.getTime())) {
    return { ok: false, error: 'Invalid timestamp' };
  }
  return { ok: true, date: parsed };
}

export function createProjectsRouter(store) {
  const router = express.Router();
  router.use(requireAuth);

  router.get('/', async (req, res) => {
    const projects = await store.listProjects(req.user.id);
    const deletedProjects =
      typeof store.listDeletedProjects === 'function'
        ? await store.listDeletedProjects(req.user.id)
        : [];
    return res.json({ projects, deletedProjects });
  });

  router.post('/', async (req, res) => {
    const name = String(req.body?.name || 'Untitled Project').trim().slice(0, 120);
    const clientId = req.body?.clientId ? String(req.body.clientId).trim() : null;
    const filesInput = req.body?.files ?? [];

    const check = validateProjectFiles(filesInput);
    if (!check.ok) {
      return res.status(400).json({ error: check.error });
    }

    const tsCheck = parseOptionalDate(req.body?.updatedAt);
    if (!tsCheck.ok) {
      return res.status(400).json({ error: 'Invalid updatedAt timestamp' });
    }

    const project = await store.createProject(req.user.id, {
      name: name || 'Untitled Project',
      clientId,
      files: check.files,
      updatedAt: tsCheck.date,
    });
    return res.status(201).json({ project });
  });

  router.put('/:id/files', async (req, res) => {
    const check = validateProjectFiles(req.body?.files);
    if (!check.ok) {
      return res.status(400).json({ error: check.error });
    }

    const tsCheck = parseOptionalDate(req.body?.updatedAt);
    if (!tsCheck.ok) {
      return res.status(400).json({ error: 'Invalid updatedAt timestamp' });
    }

    const name =
      typeof req.body?.name === 'string'
        ? req.body.name.trim().slice(0, 120)
        : undefined;

    const updated = await store.upsertProjectFiles(
      req.user.id,
      req.params.id,
      check.files,
      name,
      tsCheck.date
    );

    if (!updated) {
      return res.status(404).json({ error: 'Project not found' });
    }
    return res.json({ project: updated });
  });

  router.delete('/:id', async (req, res) => {
    const tsCheck = parseOptionalDate(
      req.body?.deletedAt ?? req.query?.deletedAt
    );
    if (!tsCheck.ok) {
      return res.status(400).json({ error: 'Invalid deletedAt timestamp' });
    }

    const deleted = await store.deleteProject(
      req.user.id,
      req.params.id,
      tsCheck.date
    );
    if (!deleted) {
      return res.status(404).json({ error: 'Project not found' });
    }
    return res.json({ ok: true });
  });

  return router;
}
