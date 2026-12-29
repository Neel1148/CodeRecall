import express from 'express';
import { requireAuth } from '../middleware/auth.js';
import { validateProjectFiles } from '../utils/validation.js';

export function createProjectsRouter(store) {
  const router = express.Router();
  router.use(requireAuth);

  router.get('/', async (req, res) => {
    const projects = await store.listProjects(req.user.id);
    return res.json({ projects });
  });

  router.post('/', async (req, res) => {
    const name = String(req.body?.name || 'Untitled Project').trim().slice(0, 120);
    const clientId = req.body?.clientId ? String(req.body.clientId).trim() : null;
    const filesInput = req.body?.files ?? [];

    const check = validateProjectFiles(filesInput);
    if (!check.ok) {
      return res.status(400).json({ error: check.error });
    }

    const project = await store.createProject(req.user.id, {
      name: name || 'Untitled Project',
      clientId,
      files: check.files,
    });
    return res.status(201).json({ project });
  });

  router.put('/:id/files', async (req, res) => {
    const check = validateProjectFiles(req.body?.files);
    if (!check.ok) {
      return res.status(400).json({ error: check.error });
    }

    const name =
      typeof req.body?.name === 'string'
        ? req.body.name.trim().slice(0, 120)
        : undefined;

    const updated = await store.upsertProjectFiles(
      req.user.id,
      req.params.id,
      check.files,
      name
    );

    if (!updated) {
      return res.status(404).json({ error: 'Project not found' });
    }
    return res.json({ project: updated });
  });

  router.delete('/:id', async (req, res) => {
    const deleted = await store.deleteProject(req.user.id, req.params.id);
    if (!deleted) {
      return res.status(404).json({ error: 'Project not found' });
    }
    return res.json({ ok: true });
  });

  return router;
}
