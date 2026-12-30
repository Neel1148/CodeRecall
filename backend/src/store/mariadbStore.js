import mysql from 'mysql2/promise';
import { env } from '../config/env.js';
import { ACADEMY_COURSES, BADGE_DEFINITIONS, getCourseById, getLessonById } from '../data/academy/index.js';
import { runIsolatedJob } from '../workers/executionWorker.js';

let pool = null;

function getPool() {
  if (!pool) {
    throw new Error('MariaDB pool not initialized. Call mariadbStore.init() first.');
  }
  return pool;
}

function parseJson(raw, fallback) {
  if (raw == null) return fallback;
  if (typeof raw === 'object') return raw;
  try {
    return JSON.parse(raw);
  } catch {
    return fallback;
  }
}

function formatUser(row) {
  if (!row) return null;
  return {
    _id: String(row.id),
    id: String(row.id),
    email: row.email,
    passwordHash: row.password_hash,
    name: row.name,
    onboarding: parseJson(row.onboarding_json, {
      experienceLevel: 'beginner',
      interests: ['flutter', 'mern'],
      dailyTargetMinutes: 15,
      learningGoal: '',
      completed: false,
    }),
  };
}

export const mariadbStore = {
  async init() {
    const conn = await mysql.createConnection({
      host: env.mariadbHost,
      port: env.mariadbPort,
      user: env.mariadbUser,
      password: env.mariadbPassword,
    });
    await conn.query(
      `CREATE DATABASE IF NOT EXISTS \`${env.mariadbDatabase.replace(/`/g, '')}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`
    );
    await conn.end();

    pool = mysql.createPool({
      host: env.mariadbHost,
      port: env.mariadbPort,
      user: env.mariadbUser,
      password: env.mariadbPassword,
      database: env.mariadbDatabase,
      waitForConnections: true,
      connectionLimit: 10,
    });

    await pool.query(`
      CREATE TABLE IF NOT EXISTS users (
        id INT AUTO_INCREMENT PRIMARY KEY,
        email VARCHAR(255) NOT NULL UNIQUE,
        password_hash VARCHAR(255) NOT NULL,
        name VARCHAR(120) NOT NULL DEFAULT 'Developer',
        onboarding_json JSON NOT NULL,
        created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS projects (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        client_id VARCHAR(100) NULL,
        name VARCHAR(120) NOT NULL DEFAULT 'Untitled Project',
        updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
        deleted_at DATETIME(3) NULL,
        UNIQUE KEY uq_user_client (user_id, client_id),
        INDEX idx_projects_user (user_id),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS project_files (
        id INT AUTO_INCREMENT PRIMARY KEY,
        project_id INT NOT NULL,
        user_id INT NOT NULL,
        path VARCHAR(255) NOT NULL,
        content MEDIUMTEXT NOT NULL,
        UNIQUE KEY uq_project_path (project_id, path),
        FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS progress (
        user_id INT PRIMARY KEY,
        completed_lesson_ids JSON NOT NULL,
        total_submissions INT NOT NULL DEFAULT 0,
        total_checks_passed INT NOT NULL DEFAULT 0,
        total_checks_attempted INT NOT NULL DEFAULT 0,
        independent_completions INT NOT NULL DEFAULT 0,
        total_hints_used INT NOT NULL DEFAULT 0,
        streak_days INT NOT NULL DEFAULT 0,
        daily_minutes INT NOT NULL DEFAULT 0,
        memory_cards JSON NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS ai_sessions (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        date_key VARCHAR(10) NOT NULL,
        request_count INT NOT NULL DEFAULT 0,
        last_endpoint VARCHAR(100) NULL,
        UNIQUE KEY uq_user_date (user_id, date_key),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS execution_jobs (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        language VARCHAR(32) NOT NULL,
        status VARCHAR(32) NOT NULL,
        stdout MEDIUMTEXT NOT NULL,
        stderr MEDIUMTEXT NOT NULL,
        exit_code INT NOT NULL DEFAULT 0,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS courses (
        id VARCHAR(64) PRIMARY KEY,
        slug VARCHAR(64) NOT NULL UNIQUE,
        title VARCHAR(180) NOT NULL,
        description TEXT NOT NULL,
        language VARCHAR(40) NOT NULL,
        difficulty VARCHAR(32) NOT NULL,
        estimated_hours INT NOT NULL DEFAULT 1,
        icon_key VARCHAR(40) NOT NULL DEFAULT 'code',
        what_you_learn_json JSON NOT NULL,
        prerequisites_json JSON NOT NULL,
        total_modules INT NOT NULL DEFAULT 0,
        total_lessons INT NOT NULL DEFAULT 0,
        is_popular TINYINT(1) NOT NULL DEFAULT 0
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS modules (
        id VARCHAR(64) PRIMARY KEY,
        course_id VARCHAR(64) NOT NULL,
        section_title VARCHAR(120) NULL,
        title VARCHAR(180) NOT NULL,
        description TEXT NOT NULL,
        order_index INT NOT NULL DEFAULT 0,
        is_project_module TINYINT(1) NOT NULL DEFAULT 0,
        FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS lessons (
        id VARCHAR(64) PRIMARY KEY,
        module_id VARCHAR(64) NOT NULL,
        course_id VARCHAR(64) NOT NULL,
        title VARCHAR(200) NOT NULL,
        difficulty VARCHAR(32) NOT NULL DEFAULT 'beginner',
        estimated_minutes INT NOT NULL DEFAULT 12,
        order_index INT NOT NULL DEFAULT 0,
        prerequisite_lesson_id VARCHAR(64) NULL,
        next_lesson_id VARCHAR(64) NULL,
        FOREIGN KEY (module_id) REFERENCES modules(id) ON DELETE CASCADE,
        FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS lesson_content (
        lesson_id VARCHAR(64) PRIMARY KEY,
        objectives_json JSON NOT NULL,
        simple_explanation MEDIUMTEXT NOT NULL,
        detailed_explanation MEDIUMTEXT NOT NULL,
        syntax_explanation TEXT NOT NULL,
        code_examples_json JSON NOT NULL,
        line_by_line_json JSON NOT NULL,
        expected_output TEXT NOT NULL,
        common_mistakes_json JSON NOT NULL,
        practical_examples_json JSON NOT NULL,
        summary TEXT NOT NULL,
        next_lesson_recommendation TEXT NOT NULL,
        FOREIGN KEY (lesson_id) REFERENCES lessons(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS exercises (
        id VARCHAR(80) PRIMARY KEY,
        lesson_id VARCHAR(64) NOT NULL,
        title VARCHAR(180) NOT NULL,
        description TEXT NOT NULL,
        difficulty VARCHAR(32) NOT NULL DEFAULT 'beginner',
        language VARCHAR(40) NOT NULL DEFAULT 'html',
        starter_code MEDIUMTEXT NOT NULL,
        expected_output TEXT NOT NULL,
        hints_json JSON NOT NULL,
        solution_code MEDIUMTEXT NOT NULL,
        solution_explanation TEXT NOT NULL,
        validation_rules_json JSON NOT NULL,
        FOREIGN KEY (lesson_id) REFERENCES lessons(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS quizzes (
        id VARCHAR(80) PRIMARY KEY,
        lesson_id VARCHAR(64) NOT NULL,
        title VARCHAR(200) NOT NULL,
        passing_score INT NOT NULL DEFAULT 70,
        FOREIGN KEY (lesson_id) REFERENCES lessons(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS quiz_questions (
        id VARCHAR(80) PRIMARY KEY,
        quiz_id VARCHAR(80) NOT NULL,
        question TEXT NOT NULL,
        options_json JSON NOT NULL,
        correct_index INT NOT NULL,
        explanation TEXT NOT NULL,
        order_index INT NOT NULL DEFAULT 0,
        FOREIGN KEY (quiz_id) REFERENCES quizzes(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS user_enrollments (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        course_id VARCHAR(64) NOT NULL,
        enrolled_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
        completed_at DATETIME(3) NULL,
        progress_percent INT NOT NULL DEFAULT 0,
        UNIQUE KEY uq_user_course (user_id, course_id),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS lesson_progress (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        lesson_id VARCHAR(64) NOT NULL,
        course_id VARCHAR(64) NOT NULL,
        completed TINYINT(1) NOT NULL DEFAULT 1,
        xp_earned INT NOT NULL DEFAULT 50,
        completed_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
        UNIQUE KEY uq_user_lesson (user_id, lesson_id),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS quiz_results (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        quiz_id VARCHAR(80) NOT NULL,
        lesson_id VARCHAR(64) NOT NULL,
        course_id VARCHAR(64) NOT NULL,
        score INT NOT NULL,
        total INT NOT NULL,
        passed TINYINT(1) NOT NULL DEFAULT 0,
        answers_json JSON NOT NULL,
        submitted_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
        INDEX idx_quiz_user (user_id),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    await pool.query(`
      CREATE TABLE IF NOT EXISTS certificates (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        course_id VARCHAR(64) NOT NULL,
        certificate_code VARCHAR(80) NOT NULL UNIQUE,
        issued_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
        UNIQUE KEY uq_cert_user_course (user_id, course_id),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    await this.seedAcademyCatalog();
  },

  async seedAcademyCatalog() {
    for (const c of ACADEMY_COURSES) {
      await getPool().query(
        `INSERT INTO courses (id, slug, title, description, language, difficulty, estimated_hours, icon_key, what_you_learn_json, prerequisites_json, total_modules, total_lessons, is_popular)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE title = VALUES(title), description = VALUES(description), total_modules = VALUES(total_modules), total_lessons = VALUES(total_lessons)`,
        [
          c.id,
          c.slug,
          c.title,
          c.description,
          c.language,
          c.difficulty,
          c.estimatedHours,
          c.iconKey,
          JSON.stringify(c.whatYouLearn),
          JSON.stringify(c.prerequisites),
          c.totalModules,
          c.totalLessons,
          c.isPopular ? 1 : 0,
        ]
      );

      for (let mi = 0; mi < c.modules.length; mi++) {
        const m = c.modules[mi];
        await getPool().query(
          `INSERT INTO modules (id, course_id, section_title, title, description, order_index, is_project_module)
           VALUES (?, ?, ?, ?, ?, ?, ?)
           ON DUPLICATE KEY UPDATE title = VALUES(title), description = VALUES(description)`,
          [m.id, c.id, m.sectionTitle || null, m.title, m.description, mi + 1, m.isProjectModule ? 1 : 0]
        );

        for (const l of m.lessons) {
          await getPool().query(
            `INSERT INTO lessons (id, module_id, course_id, title, difficulty, estimated_minutes, order_index, prerequisite_lesson_id, next_lesson_id)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
             ON DUPLICATE KEY UPDATE title = VALUES(title), next_lesson_id = VALUES(next_lesson_id)`,
            [l.id, m.id, c.id, l.title, l.difficulty, l.estimatedMinutes, l.orderIndex, l.prerequisiteLessonId, l.nextLessonId]
          );

          await getPool().query(
            `INSERT INTO lesson_content (lesson_id, objectives_json, simple_explanation, detailed_explanation, syntax_explanation, code_examples_json, line_by_line_json, expected_output, common_mistakes_json, practical_examples_json, summary, next_lesson_recommendation)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
             ON DUPLICATE KEY UPDATE simple_explanation = VALUES(simple_explanation), detailed_explanation = VALUES(detailed_explanation)`,
            [
              l.id,
              JSON.stringify(l.objectives),
              l.simpleExplanation,
              l.detailedExplanation,
              l.syntaxExplanation,
              JSON.stringify(l.codeExamples),
              JSON.stringify(l.lineByLineExplanation),
              l.expectedOutput,
              JSON.stringify(l.commonMistakes),
              JSON.stringify(l.practicalExamples),
              l.summary,
              l.nextLessonRecommendation,
            ]
          );

          for (const ex of l.exercises || []) {
            await getPool().query(
              `INSERT INTO exercises (id, lesson_id, title, description, difficulty, language, starter_code, expected_output, hints_json, solution_code, solution_explanation, validation_rules_json)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
               ON DUPLICATE KEY UPDATE title = VALUES(title), solution_code = VALUES(solution_code)`,
              [
                ex.id,
                l.id,
                ex.title,
                ex.description,
                ex.difficulty,
                ex.language,
                ex.starterCode || '',
                ex.expectedOutput || '',
                JSON.stringify(ex.hints || []),
                ex.solutionCode || '',
                ex.solutionExplanation || '',
                JSON.stringify(ex.validationRules || {}),
              ]
            );
          }

          if (l.quiz && l.quiz.length > 0) {
            const qid = `quiz-${l.id}`;
            await getPool().query(
              `INSERT INTO quizzes (id, lesson_id, title, passing_score) VALUES (?, ?, ?, 70)
               ON DUPLICATE KEY UPDATE title = VALUES(title)`,
              [qid, l.id, `${l.title} Quiz`]
            );
            for (let qi = 0; qi < l.quiz.length; qi++) {
              const qq = l.quiz[qi];
              await getPool().query(
                `INSERT INTO quiz_questions (id, quiz_id, question, options_json, correct_index, explanation, order_index)
                 VALUES (?, ?, ?, ?, ?, ?, ?)
                 ON DUPLICATE KEY UPDATE question = VALUES(question), correct_index = VALUES(correct_index)`,
                [qq.id, qid, qq.question, JSON.stringify(qq.options), qq.correctIndex, qq.explanation, qi + 1]
              );
            }
          }
        }
      }
    }
  },

  async close() {
    if (pool) {
      await pool.end();
      pool = null;
    }
  },

  async findUserByEmail(email) {
    const [rows] = await getPool().query(
      'SELECT * FROM users WHERE email = ? LIMIT 1',
      [email.toLowerCase().trim()]
    );
    return formatUser(rows[0]);
  },

  async findUserById(id) {
    const [rows] = await getPool().query(
      'SELECT * FROM users WHERE id = ? LIMIT 1',
      [Number(id)]
    );
    return formatUser(rows[0]);
  },

  async createUser({ email, passwordHash, name }) {
    const onboarding = {
      experienceLevel: 'beginner',
      interests: ['flutter', 'mern'],
      dailyTargetMinutes: 15,
      learningGoal: '',
      completed: false,
    };
    const [res] = await getPool().query(
      'INSERT INTO users (email, password_hash, name, onboarding_json) VALUES (?, ?, ?, ?)',
      [email.toLowerCase().trim(), passwordHash, name || 'Developer', JSON.stringify(onboarding)]
    );
    return this.findUserById(res.insertId);
  },

  async updateOnboarding(userId, onboarding) {
    await getPool().query(
      'UPDATE users SET onboarding_json = ? WHERE id = ?',
      [JSON.stringify(onboarding), Number(userId)]
    );
    return this.findUserById(userId);
  },

  async listProjects(userId) {
    const [projects] = await getPool().query(
      'SELECT * FROM projects WHERE user_id = ? AND deleted_at IS NULL ORDER BY updated_at DESC',
      [Number(userId)]
    );
    if (projects.length === 0) return [];
    const ids = projects.map((p) => p.id);
    const [files] = await getPool().query(
      `SELECT project_id, path, content FROM project_files WHERE user_id = ? AND project_id IN (${ids.map(() => '?').join(',')})`,
      [Number(userId), ...ids]
    );
    const byProject = new Map();
    for (const f of files) {
      if (!byProject.has(f.project_id)) byProject.set(f.project_id, []);
      byProject.get(f.project_id).push({ path: f.path, content: f.content });
    }
    return projects.map((p) => ({
      id: String(p.id),
      clientId: p.client_id || null,
      name: p.name,
      updatedAt: new Date(p.updated_at).toISOString(),
      files: byProject.get(p.id) || [],
    }));
  },

  async listDeletedProjects(userId) {
    const [rows] = await getPool().query(
      'SELECT id, client_id, deleted_at FROM projects WHERE user_id = ? AND deleted_at IS NOT NULL',
      [Number(userId)]
    );
    return rows.map((p) => ({
      id: String(p.id),
      clientId: p.client_id || null,
      deletedAt: new Date(p.deleted_at).toISOString(),
    }));
  },

  async _getProjectFiles(projectId, userId) {
    const [rows] = await getPool().query(
      'SELECT path, content FROM project_files WHERE project_id = ? AND user_id = ?',
      [Number(projectId), Number(userId)]
    );
    return rows.map((f) => ({ path: f.path, content: f.content }));
  },

  async _findProjectRow(userId, idOrClientId, { activeOnly = false } = {}) {
    const numId = /^\d+$/.test(String(idOrClientId)) ? Number(idOrClientId) : -1;
    const deletedClause = activeOnly ? 'AND deleted_at IS NULL' : '';
    const [rows] = await getPool().query(
      `SELECT * FROM projects WHERE user_id = ? ${deletedClause} AND (id = ? OR client_id = ?) LIMIT 1`,
      [Number(userId), numId, String(idOrClientId)]
    );
    return rows[0] || null;
  },

  async createProject(userId, { name, clientId, files, updatedAt }) {
    const uid = Number(userId);
    let existing = null;
    if (clientId) {
      const [rows] = await getPool().query(
        'SELECT * FROM projects WHERE user_id = ? AND client_id = ? LIMIT 1',
        [uid, clientId]
      );
      existing = rows[0] || null;
    }

    const clientTime = updatedAt ? new Date(updatedAt).getTime() : null;
    let projectId;
    let finalName = name || 'Untitled Project';
    let finalUpdatedAt = updatedAt ? new Date(updatedAt) : new Date();

    if (existing) {
      if (existing.deleted_at != null) {
        const deletedTime = new Date(existing.deleted_at).getTime();
        if (clientTime === null || clientTime <= deletedTime) {
          return {
            id: String(existing.id),
            clientId: existing.client_id || null,
            name: existing.name,
            updatedAt: new Date(existing.updated_at).toISOString(),
            deletedAt: new Date(existing.deleted_at).toISOString(),
            files: [],
          };
        }
      } else {
        const serverTime = new Date(existing.updated_at).getTime();
        if (clientTime !== null && clientTime <= serverTime) {
          return {
            id: String(existing.id),
            clientId: existing.client_id || null,
            name: existing.name,
            updatedAt: new Date(existing.updated_at).toISOString(),
            files: await this._getProjectFiles(existing.id, uid),
          };
        }
      }

      projectId = existing.id;
      finalName = name || existing.name;
      await getPool().query(
        'UPDATE projects SET name = ?, updated_at = ?, deleted_at = NULL WHERE id = ? AND user_id = ?',
        [finalName, finalUpdatedAt, projectId, uid]
      );
    } else {
      const [res] = await getPool().query(
        'INSERT INTO projects (user_id, client_id, name, updated_at) VALUES (?, ?, ?, ?)',
        [uid, clientId || null, finalName, finalUpdatedAt]
      );
      projectId = res.insertId;
    }

    if (files && files.length > 0) {
      for (const f of files) {
        await getPool().query(
          `INSERT INTO project_files (project_id, user_id, path, content)
           VALUES (?, ?, ?, ?)
           ON DUPLICATE KEY UPDATE content = VALUES(content)`,
          [projectId, uid, f.path, f.content]
        );
      }
    }

    return {
      id: String(projectId),
      clientId: clientId || existing?.client_id || null,
      name: finalName,
      updatedAt: finalUpdatedAt.toISOString(),
      files: await this._getProjectFiles(projectId, uid),
    };
  },

  async findProjectOwnedBy(userId, projectId) {
    return this._findProjectRow(userId, projectId, { activeOnly: true });
  },

  async upsertProjectFiles(userId, projectId, files, name, updatedAt) {
    const uid = Number(userId);
    const project = await this._findProjectRow(uid, projectId, {
      activeOnly: true,
    });
    if (!project) return null;

    if (
      updatedAt &&
      new Date(updatedAt).getTime() <= new Date(project.updated_at).getTime()
    ) {
      return {
        id: String(project.id),
        clientId: project.client_id || null,
        name: project.name,
        updatedAt: new Date(project.updated_at).toISOString(),
        files: await this._getProjectFiles(project.id, uid),
      };
    }

    const nextName = name || project.name;
    const nextUpdatedAt = updatedAt ? new Date(updatedAt) : new Date();
    await getPool().query(
      'UPDATE projects SET name = ?, updated_at = ? WHERE id = ? AND user_id = ?',
      [nextName, nextUpdatedAt, project.id, uid]
    );

    for (const f of files) {
      await getPool().query(
        `INSERT INTO project_files (project_id, user_id, path, content)
         VALUES (?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE content = VALUES(content)`,
        [project.id, uid, f.path, f.content]
      );
    }

    return {
      id: String(project.id),
      clientId: project.client_id || null,
      name: nextName,
      updatedAt: nextUpdatedAt.toISOString(),
      files: await this._getProjectFiles(project.id, uid),
    };
  },

  async deleteProject(userId, projectId, deletedAt) {
    const uid = Number(userId);
    const project = await this._findProjectRow(uid, projectId);
    if (!project) return false;
    if (project.deleted_at != null) return true;

    const effectiveDeletedAt = deletedAt ? new Date(deletedAt) : new Date();
    if (
      deletedAt &&
      effectiveDeletedAt.getTime() < new Date(project.updated_at).getTime()
    ) {
      return false;
    }

    await getPool().query(
      'UPDATE projects SET deleted_at = ?, updated_at = ? WHERE id = ? AND user_id = ?',
      [effectiveDeletedAt, effectiveDeletedAt, project.id, uid]
    );
    await getPool().query(
      'DELETE FROM project_files WHERE project_id = ? AND user_id = ?',
      [project.id, uid]
    );
    return true;
  },

  async recordRecallSubmission(userId, { topicId, passed, total, hintsUsed }) {
    const uid = Number(userId);
    const score = total > 0 ? passed / total : 0;
    const isIndependent = score >= 0.8 && hintsUsed === 0;

    const [rows] = await getPool().query(
      'SELECT * FROM progress WHERE user_id = ? LIMIT 1',
      [uid]
    );
    let row = rows[0];
    if (!row) {
      await getPool().query(
        'INSERT INTO progress (user_id, completed_lesson_ids, memory_cards) VALUES (?, ?, ?)',
        [uid, '[]', '[]']
      );
      row = {
        completed_lesson_ids: '[]',
        total_submissions: 0,
        total_checks_passed: 0,
        total_checks_attempted: 0,
        independent_completions: 0,
        total_hints_used: 0,
        streak_days: 0,
        daily_minutes: 0,
        memory_cards: '[]',
      };
    }

    const cards = parseJson(row.memory_cards, []);
    const idx = cards.findIndex((c) => c.topicId === topicId);
    const prevInterval = idx >= 0 ? cards[idx].intervalDays : 1;
    const prevEase = idx >= 0 ? cards[idx].easeFactor : 2.5;
    const nextInterval =
      score < 0.8 ? 1 : Math.max(1, Math.round(prevInterval * prevEase));
    const nextEase = Math.max(1.3, prevEase + (score >= 0.8 ? 0.1 : -0.2));
    const nextReviewAt = new Date(
      Date.now() + nextInterval * 24 * 60 * 60 * 1000
    ).toISOString();

    const card = {
      topicId,
      intervalDays: nextInterval,
      easeFactor: nextEase,
      nextReviewAt,
      lastScore: score,
    };
    if (idx >= 0) cards[idx] = card;
    else cards.push(card);

    await getPool().query(
      `UPDATE progress SET
         total_submissions = total_submissions + 1,
         total_checks_passed = total_checks_passed + ?,
         total_checks_attempted = total_checks_attempted + ?,
         independent_completions = independent_completions + ?,
         total_hints_used = total_hints_used + ?,
         memory_cards = ?
       WHERE user_id = ?`,
      [passed, total, isIndependent ? 1 : 0, hintsUsed, JSON.stringify(cards), uid]
    );

    return this.getProgress(uid);
  },

  async getProgress(userId) {
    const [rows] = await getPool().query(
      'SELECT * FROM progress WHERE user_id = ? LIMIT 1',
      [Number(userId)]
    );
    const doc = rows[0];
    if (!doc) {
      return {
        completedLessonIds: [],
        recallAccuracy: 0,
        independentRate: 0,
        totalHintsUsed: 0,
        streakDays: 0,
        dailyMinutes: 0,
        memoryCards: [],
      };
    }
    const accuracy =
      doc.total_checks_attempted > 0
        ? Math.round((doc.total_checks_passed / doc.total_checks_attempted) * 100)
        : 0;
    const independentRate =
      doc.total_submissions > 0
        ? Math.round((doc.independent_completions / doc.total_submissions) * 100)
        : 0;
    return {
      completedLessonIds: parseJson(doc.completed_lesson_ids, []),
      recallAccuracy: accuracy,
      independentRate,
      totalHintsUsed: doc.total_hints_used,
      streakDays: doc.streak_days,
      dailyMinutes: doc.daily_minutes,
      memoryCards: parseJson(doc.memory_cards, []),
    };
  },

  async consumeAiQuota(userId, dailyLimit, endpoint) {
    const uid = Number(userId);
    const dateKey = new Date().toISOString().slice(0, 10);
    await getPool().query(
      `INSERT IGNORE INTO ai_sessions (user_id, date_key, request_count) VALUES (?, ?, 0)`,
      [uid, dateKey]
    );
    const [rows] = await getPool().query(
      'SELECT request_count FROM ai_sessions WHERE user_id = ? AND date_key = ? LIMIT 1',
      [uid, dateKey]
    );
    const count = rows[0]?.request_count ?? 0;
    if (count >= dailyLimit) {
      return { allowed: false, remaining: 0 };
    }
    const nextCount = count + 1;
    await getPool().query(
      'UPDATE ai_sessions SET request_count = ?, last_endpoint = ? WHERE user_id = ? AND date_key = ?',
      [nextCount, endpoint || null, uid, dateKey]
    );
    return {
      allowed: true,
      remaining: Math.max(0, dailyLimit - nextCount),
    };
  },

  async createExecutionJob(userId, { language, code }) {
    const uid = Number(userId);
    const outcome = await runIsolatedJob({ language, code });
    const [res] = await getPool().query(
      'INSERT INTO execution_jobs (user_id, language, status, stdout, stderr, exit_code) VALUES (?, ?, ?, ?, ?, ?)',
      [uid, language, outcome.status, outcome.stdout, outcome.stderr, outcome.exitCode]
    );
    return {
      id: String(res.insertId),
      language,
      status: outcome.status,
      stdout: outcome.stdout,
      stderr: outcome.stderr,
      exitCode: outcome.exitCode,
    };
  },

  async getExecutionJob(userId, jobId) {
    const [rows] = await getPool().query(
      'SELECT * FROM execution_jobs WHERE id = ? AND user_id = ? LIMIT 1',
      [Number(jobId), Number(userId)]
    );
    const job = rows[0];
    if (!job) return null;
    return {
      id: String(job.id),
      language: job.language,
      status: job.status,
      stdout: job.stdout,
      stderr: job.stderr,
      exitCode: job.exit_code,
    };
  },

  async enrollInCourse(userId, courseId) {
    const uid = Number(userId);
    await getPool().query(
      `INSERT IGNORE INTO user_enrollments (user_id, course_id, progress_percent) VALUES (?, ?, 0)`,
      [uid, courseId]
    );
    const [rows] = await getPool().query(
      'SELECT * FROM user_enrollments WHERE user_id = ? AND course_id = ? LIMIT 1',
      [uid, courseId]
    );
    const row = rows[0];
    return {
      courseId: row.course_id,
      enrolledAt: row.enrolled_at,
      completedAt: row.completed_at,
      progressPercent: row.progress_percent,
    };
  },

  async completeLesson(userId, lessonId, { xpEarned = 50, completedAt } = {}) {
    const uid = Number(userId);
    const lesson = getLessonById(lessonId);
    if (!lesson) return null;

    await this.enrollInCourse(uid, lesson.courseId);
    await getPool().query(
      `INSERT IGNORE INTO lesson_progress (user_id, lesson_id, course_id, completed, xp_earned, completed_at)
       VALUES (?, ?, ?, 1, ?, ?)`,
      [uid, lessonId, lesson.courseId, xpEarned, completedAt ? new Date(completedAt) : new Date()]
    );

    const [doneRows] = await getPool().query(
      'SELECT COUNT(*) AS cnt FROM lesson_progress WHERE user_id = ? AND course_id = ?',
      [uid, lesson.courseId]
    );
    const course = getCourseById(lesson.courseId);
    const pct = course?.totalLessons
      ? Math.round(((doneRows[0]?.cnt || 0) / course.totalLessons) * 100)
      : 0;

    await getPool().query(
      `UPDATE user_enrollments SET progress_percent = ?, completed_at = CASE WHEN ? >= 100 AND completed_at IS NULL THEN NOW(3) ELSE completed_at END
       WHERE user_id = ? AND course_id = ?`,
      [pct, pct, uid, lesson.courseId]
    );

    if (pct >= 100) {
      await getPool().query(
        `INSERT IGNORE INTO certificates (user_id, course_id, certificate_code) VALUES (?, ?, ?)`,
        [uid, lesson.courseId, `CR-${lesson.courseId.toUpperCase()}-${uid}`]
      );
    }

    return this.getUserAcademyProgress(uid);
  },

  async submitQuizResult(userId, quizId, { lessonId, courseId, answers, score, total, passed }) {
    const uid = Number(userId);
    await getPool().query(
      `INSERT INTO quiz_results (user_id, quiz_id, lesson_id, course_id, score, total, passed, answers_json)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [uid, quizId, lessonId, courseId, score, total, passed ? 1 : 0, JSON.stringify(answers || [])]
    );
    return {
      quizId,
      lessonId,
      courseId,
      answers,
      score,
      total,
      passed,
      submittedAt: new Date().toISOString(),
    };
  },

  async getUserAcademyProgress(userId) {
    const uid = Number(userId);
    const [enrRows] = await getPool().query('SELECT * FROM user_enrollments WHERE user_id = ?', [uid]);
    const [lpRows] = await getPool().query('SELECT lesson_id, xp_earned FROM lesson_progress WHERE user_id = ?', [uid]);
    const [qrRows] = await getPool().query('SELECT * FROM quiz_results WHERE user_id = ? ORDER BY submitted_at DESC', [uid]);
    const [certRows] = await getPool().query('SELECT * FROM certificates WHERE user_id = ?', [uid]);

    const completedLessonIds = lpRows.map((r) => r.lesson_id);
    const quizResults = qrRows.map((r) => ({
      quizId: r.quiz_id,
      lessonId: r.lesson_id,
      courseId: r.course_id,
      score: r.score,
      total: r.total,
      passed: Boolean(r.passed),
      answers: parseJson(r.answers_json, []),
      submittedAt: r.submitted_at,
    }));
    const certificates = certRows.map((c) => ({
      courseId: c.course_id,
      courseTitle: getCourseById(c.course_id)?.title || c.course_id,
      certificateCode: c.certificate_code,
      issuedAt: c.issued_at,
    }));

    const totalXp =
      lpRows.reduce((s, r) => s + (r.xp_earned || 50), 0) +
      quizResults.filter((q) => q.passed).length * 25;
    const streakDays = completedLessonIds.length > 0 ? 1 : 0;

    return {
      enrollments: enrRows.map((e) => ({
        courseId: e.course_id,
        enrolledAt: e.enrolled_at,
        completedAt: e.completed_at,
        progressPercent: e.progress_percent,
      })),
      completedLessonIds,
      quizResults,
      certificates,
      totalXp,
      streakDays,
      badges: BADGE_DEFINITIONS.map((b) => ({
        ...b,
        earned:
          (b.id === 'first-lesson' && completedLessonIds.length >= 1) ||
          (b.id === 'five-lessons' && completedLessonIds.length >= 5) ||
          (b.id === 'quiz-ace' && quizResults.some((q) => q.total > 0 && q.score === q.total)) ||
          (b.id === 'streak-3' && streakDays >= 3) ||
          (b.id === 'course-grad' && certificates.length >= 1),
      })),
    };
  },
};
