import express from 'express';
import bcrypt from 'bcryptjs';
import { requireAuth, signToken } from '../middleware/auth.js';

function sanitizeUser(user) {
  return {
    id: String(user.id || user._id),
    email: user.email,
    name: user.name || 'Developer',
    onboarding: user.onboarding || {
      experienceLevel: 'beginner',
      interests: ['flutter', 'mern'],
      dailyTargetMinutes: 15,
      learningGoal: '',
      completed: false,
    },
  };
}

export function createAuthRouter(store) {
  const router = express.Router();

  router.post('/register', async (req, res) => {
    try {
      const email = String(req.body?.email || '').trim().toLowerCase();
      const password = String(req.body?.password || '');
      const name = String(req.body?.name || 'Developer').trim();

      if (!email || !email.includes('@')) {
        return res.status(400).json({ error: 'Valid email is required' });
      }
      if (password.length < 6) {
        return res
          .status(400)
          .json({ error: 'Password must be at least 6 characters' });
      }

      const existing = await store.findUserByEmail(email);
      if (existing) {
        return res.status(409).json({ error: 'Email already registered' });
      }

      const passwordHash = await bcrypt.hash(password, 10);
      const user = await store.createUser({ email, passwordHash, name });
      const token = signToken(user);

      return res.status(201).json({ token, user: sanitizeUser(user) });
    } catch (err) {
      return res.status(500).json({ error: 'Registration failed' });
    }
  });

  router.post('/login', async (req, res) => {
    try {
      const email = String(req.body?.email || '').trim().toLowerCase();
      const password = String(req.body?.password || '');

      const user = await store.findUserByEmail(email);
      if (!user) {
        return res.status(401).json({ error: 'Invalid credentials' });
      }

      const valid = await bcrypt.compare(password, user.passwordHash);
      if (!valid) {
        return res.status(401).json({ error: 'Invalid credentials' });
      }

      const token = signToken(user);
      return res.json({ token, user: sanitizeUser(user) });
    } catch {
      return res.status(500).json({ error: 'Login failed' });
    }
  });

  router.get('/me', requireAuth, async (req, res) => {
    const user = await store.findUserById(req.user.id);
    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }
    return res.json({ user: sanitizeUser(user) });
  });

  router.put('/onboarding', requireAuth, async (req, res) => {
    const allowedLevels = ['beginner', 'intermediate', 'advanced'];
    const allowedTargets = [10, 15, 30, 60];

    const experienceLevel = allowedLevels.includes(req.body?.experienceLevel)
      ? req.body.experienceLevel
      : 'beginner';
    const dailyTargetMinutes = allowedTargets.includes(
      Number(req.body?.dailyTargetMinutes)
    )
      ? Number(req.body.dailyTargetMinutes)
      : 15;
    const interests = Array.isArray(req.body?.interests)
      ? req.body.interests.map((i) => String(i).trim()).filter(Boolean)
      : ['flutter', 'mern'];
    const learningGoal = String(req.body?.learningGoal || '').trim().slice(0, 200);

    const updated = await store.updateOnboarding(req.user.id, {
      experienceLevel,
      interests,
      dailyTargetMinutes,
      learningGoal,
      completed: true,
    });

    if (!updated) {
      return res.status(404).json({ error: 'User not found' });
    }
    return res.json({ user: sanitizeUser(updated) });
  });

  return router;
}
