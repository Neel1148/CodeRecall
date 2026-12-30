import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/core/network/api_client.dart';
import 'package:coderecall/core/theme/app_theme.dart';
import 'package:coderecall/features/auth/state/auth_state.dart';
import 'package:coderecall/features/playground/presentation/widgets/code_mirror_editor.dart';
import 'package:coderecall/features/progress/state/progress_state.dart';
import 'package:coderecall/features/recall/data/challenge_catalog.dart';
import 'package:coderecall/features/recall/data/recall_check_evaluator.dart';
import 'package:coderecall/features/recall/presentation/recall_screen.dart';
import 'package:coderecall/features/recall/presentation/result_screen.dart';
import 'package:coderecall/features/recall/state/recall_state.dart';
import 'package:coderecall/shared/models/challenge.dart';

class _MemProgressStorage implements ProgressStorage {
  UserProgress _p = const UserProgress();
  @override
  Future<UserProgress> load() async => _p;
  @override
  Future<void> save(UserProgress progress) async => _p = progress;
}

class _MemSessionStorage implements SessionStorage {
  final AuthState _s = const AuthState();
  @override
  Future<AuthState> load() async => _s;
  @override
  Future<void> save(AuthState state) async {}
}

const String _domHarnessJs = r'''
const payload = JSON.parse(process.env.CHALLENGE_PAYLOAD);

class Event {
  constructor(type, opts = {}) {
    this.type = type;
    this.cancelable = Boolean(opts.cancelable);
    this.defaultPrevented = false;
  }
  preventDefault() {
    if (this.cancelable) this.defaultPrevented = true;
  }
}

class ClassList {
  constructor(el) { this.el = el; }
  _list() {
    return (this.el._attrs.class || '').split(/\s+/).filter(Boolean);
  }
  _save(arr) {
    this.el._attrs.class = arr.join(' ');
  }
  contains(c) { return this._list().includes(c); }
  add(...cs) {
    const set = new Set(this._list());
    cs.forEach((c) => set.add(c));
    this._save([...set]);
  }
  remove(...cs) {
    const rem = new Set(cs);
    this._save(this._list().filter((c) => !rem.has(c)));
  }
  toggle(c, force) {
    const has = this.contains(c);
    const next = force === undefined ? !has : Boolean(force);
    if (next) this.add(c); else this.remove(c);
    return next;
  }
}

class Element {
  constructor(tag) {
    this.tagName = tag.toUpperCase();
    this._attrs = {};
    this.children = [];
    this.parentNode = null;
    this._text = '';
    this._listeners = {};
    this.value = '';
    this.classList = new ClassList(this);
  }
  get className() { return this._attrs.class || ''; }
  set className(v) { this._attrs.class = String(v || ''); }
  get textContent() {
    if (this.children.length === 0) return this._text;
    return this._text + this.children.map((c) => c.textContent).join('');
  }
  set textContent(v) {
    this.children = [];
    this._text = String(v ?? '');
  }
  setAttribute(k, v) { this._attrs[k] = String(v); }
  getAttribute(k) { return Object.prototype.hasOwnProperty.call(this._attrs, k) ? this._attrs[k] : null; }
  hasAttribute(k) { return Object.prototype.hasOwnProperty.call(this._attrs, k); }
  removeAttribute(k) { delete this._attrs[k]; }
  appendChild(child) {
    child.parentNode = this;
    this.children.push(child);
    return child;
  }
  remove() {
    if (!this.parentNode) return;
    const idx = this.parentNode.children.indexOf(this);
    if (idx >= 0) this.parentNode.children.splice(idx, 1);
    this.parentNode = null;
  }
  addEventListener(type, fn) {
    if (!this._listeners[type]) this._listeners[type] = [];
    this._listeners[type].push(fn);
  }
  dispatchEvent(ev) {
    const list = this._listeners[ev.type] || [];
    for (const fn of list) fn.call(this, ev);
    return !ev.defaultPrevented;
  }
  click() {
    this.dispatchEvent(new Event('click', { cancelable: true }));
  }
  querySelector(sel) { return queryAll(this, sel)[0] || null; }
  querySelectorAll(sel) { return queryAll(this, sel); }
}

function matchesSimple(el, part) {
  let s = part.trim();
  if (!s) return false;
  if (s.endsWith(':last-child')) {
    s = s.slice(0, -':last-child'.length);
    if (!el.parentNode) return false;
    const sibs = el.parentNode.children;
    if (sibs[sibs.length - 1] !== el) return false;
  }
  const notMatch = s.match(/:not\(\[([^\]]+)\]\)/);
  if (notMatch) {
    if (el.hasAttribute(notMatch[1])) return false;
    s = s.replace(notMatch[0], '');
  }
  const attrMatches = [...s.matchAll(/\[([a-zA-Z0-9_-]+)(?:=(?:"([^"]*)"|'([^']*)'|([^\]]*)))?\]/g)];
  for (const m of attrMatches) {
    const k = m[1];
    const v = m[2] ?? m[3] ?? m[4];
    if (v === undefined) {
      if (!el.hasAttribute(k)) return false;
    } else if (el.getAttribute(k) !== v) {
      return false;
    }
    s = s.replace(m[0], '');
  }
  const idMatch = s.match(/#([a-zA-Z0-9_-]+)/);
  if (idMatch) {
    if (el.getAttribute('id') !== idMatch[1]) return false;
    s = s.replace(idMatch[0], '');
  }
  const classMatches = [...s.matchAll(/\.([a-zA-Z0-9_-]+)/g)];
  for (const m of classMatches) {
    if (!el.classList.contains(m[1])) return false;
    s = s.replace(m[0], '');
  }
  if (s && s !== '*') {
    if (el.tagName.toLowerCase() !== s.toLowerCase()) return false;
  }
  return true;
}

function collectDescendants(root, out = []) {
  for (const child of root.children) {
    out.push(child);
    collectDescendants(child, out);
  }
  return out;
}

function matchesChain(el, chain, root) {
  const parts = chain.trim().split(/\s+/);
  let cur = el;
  if (!matchesSimple(cur, parts[parts.length - 1])) return false;
  for (let i = parts.length - 2; i >= 0; i--) {
    let p = cur.parentNode;
    let found = false;
    while (p && p !== root) {
      if (matchesSimple(p, parts[i])) {
        found = true;
        cur = p;
        break;
      }
      p = p.parentNode;
    }
    if (!found) return false;
  }
  return true;
}

function queryAll(root, selector) {
  const chains = selector.split(',').map((s) => s.trim()).filter(Boolean);
  const all = collectDescendants(root);
  const seen = new Set();
  const res = [];
  for (const el of all) {
    for (const ch of chains) {
      if (matchesChain(el, ch, root) && !seen.has(el)) {
        seen.add(el);
        res.push(el);
      }
    }
  }
  return res;
}

function parseHtml(html, root) {
  const voidTags = new Set(['input', 'br', 'hr', 'img', 'meta', 'link']);
  const stack = [root];
  const tokenRe = /<\/?([a-zA-Z0-9]+)([^>]*)>|([^<]+)/g;
  let m;
  while ((m = tokenRe.exec(html)) !== null) {
    if (m[3] !== undefined) {
      const txt = m[3];
      if (txt.trim()) stack[stack.length - 1]._text += txt;
      continue;
    }
    const raw = m[0];
    const tag = m[1].toLowerCase();
    if (raw.startsWith('</')) {
      for (let i = stack.length - 1; i > 0; i--) {
        if (stack[i].tagName.toLowerCase() === tag) {
          stack.length = i;
          break;
        }
      }
      continue;
    }
    const el = new Element(tag);
    const attrsStr = m[2] || '';
    const attrRe = /([a-zA-Z0-9_-]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>/]+)))?/g;
    let am;
    while ((am = attrRe.exec(attrsStr)) !== null) {
      if (am[1] === '/') continue;
      el.setAttribute(am[1], am[2] ?? am[3] ?? am[4] ?? '');
    }
    stack[stack.length - 1].appendChild(el);
    if (!voidTags.has(tag) && !raw.endsWith('/>')) {
      stack.push(el);
    }
  }
}

const root = new Element('document');
const styleEl = new Element('style');
styleEl.textContent = payload.css || '';
root.appendChild(styleEl);
parseHtml(payload.html || '', root);

global.Event = Event;
global.document = {
  createElement: (tag) => new Element(tag),
  querySelector: (sel) => root.querySelector(sel),
  querySelectorAll: (sel) => root.querySelectorAll(sel),
};

new Function(payload.js || '')();

const results = payload.checks.map((c) => {
  try {
    const fn = new Function(c.jsAssertion);
    return { id: c.id, passed: Boolean(fn()), detail: null };
  } catch (e) {
    return { id: c.id, passed: false, detail: String(e) };
  }
});

process.stdout.write(JSON.stringify(results));
''';

class _FakeBackendWorkerApi extends ApiClient {
  _FakeBackendWorkerApi(this.stdout);

  final String stdout;

  @override
  Future<Map<String, dynamic>> request({
    required String method,
    required String baseUrl,
    required String path,
    String? token,
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 150),
  }) async {
    return {
      'job': {
        'status': 'completed',
        'stdout': stdout,
        'stderr': '',
        'exitCode': 0,
      },
    };
  }
}

void main() {
  test('ChallengeCatalog includes all 10 web, Flutter, and backend challenges', () {
    expect(
      ChallengeCatalog.all.map((c) => c.id),
      [
        'navbar',
        'login-form',
        'todo-list',
        'card-grid',
        'modal',
        'tabs',
        'flutter-card',
        'flutter-riverpod',
        'express-api',
        'mongo-query',
      ],
    );
    for (final challenge in ChallengeCatalog.all) {
      expect(challenge.requirements, isNotEmpty);
      expect(challenge.checks, isNotEmpty);
      if (challenge.kind == ChallengeKind.web) {
        expect(challenge.referenceHtml.trim(), isNotEmpty);
        expect(challenge.referenceCss.trim(), isNotEmpty);
      }
      expect(challenge.referenceJs.trim(), isNotEmpty);
    }
  });

  test('Every web challenge reference solution passes all its DOM checks', () {
    for (final challenge
        in ChallengeCatalog.all.where((c) => c.kind == ChallengeKind.web)) {
      final payload = jsonEncode({
        'html': challenge.referenceHtml,
        'css': challenge.referenceCss,
        'js': challenge.referenceJs,
        'checks': challenge.checks
            .map((c) => {'id': c.id, 'jsAssertion': c.jsAssertion})
            .toList(),
      });

      final proc = Process.runSync(
        'node',
        ['-e', _domHarnessJs],
        environment: {'CHALLENGE_PAYLOAD': payload},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(
        proc.exitCode,
        0,
        reason: 'Node runner failed for ${challenge.id}: ${proc.stderr}',
      );

      final results = jsonDecode(proc.stdout as String) as List<dynamic>;
      expect(results.length, challenge.checks.length);
      for (final raw in results) {
        final r = raw as Map<String, dynamic>;
        expect(
          r['passed'],
          isTrue,
          reason:
              'Check ${r['id']} failed for ${challenge.id}: ${r['detail']}',
        );
      }
    }
  });

  testWidgets('RecallScreen challenge picker switches challenge and clears editor', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          progressStorageProvider.overrideWithValue(_MemProgressStorage()),
          sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const RecallScreen(targetId: 'navbar'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Responsive Navigation Bar'), findsWidgets);
    expect(
      find.byKey(const ValueKey('recall-editor-navbar-hard')),
      findsOneWidget,
    );

    // Open challenge picker and select Login Form
    await tester.tap(find.byKey(const Key('challenge-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login Form').last);
    await tester.pumpAndSettle();

    expect(find.text('Login Form'), findsWidgets);
    expect(
      find.byKey(const ValueKey('recall-editor-login-form-hard')),
      findsOneWidget,
    );
    expect(
      find.text(ChallengeCatalog.loginForm.requirements.first),
      findsOneWidget,
    );
  });

  test('Flutter challenges pass widget-structure checks on reference code and fail on missing structure', () {
    for (final challenge
        in ChallengeCatalog.all.where((c) => c.kind == ChallengeKind.flutter)) {
      final passed = RecallCheckEvaluator.evaluateFlutter(
        challenge,
        challenge.referenceJs,
      );
      expect(passed.every((r) => r.passed), isTrue, reason: challenge.id);

      final failed = RecallCheckEvaluator.evaluateFlutter(
        challenge,
        'class Broken extends StatelessWidget {',
      );
      expect(failed.every((r) => !r.passed), isTrue);
    }
    expect(RecallCheckEvaluator.flutterLimitNote, contains('without compiling'));
  });

  test('Backend challenges evaluate expected stdout from isolated worker', () async {
    final expressRes = await RecallCheckEvaluator.evaluateBackend(
      challenge: ChallengeCatalog.expressEndpoint,
      code: ChallengeCatalog.expressEndpoint.referenceJs,
      api: _FakeBackendWorkerApi('{"status":200,"body":{"items":["dart","node"]}}'),
      baseUrl: 'http://localhost:4000',
      token: 'tok',
    );
    expect(expressRes.every((r) => r.passed), isTrue);

    final mongoRes = await RecallCheckEvaluator.evaluateBackend(
      challenge: ChallengeCatalog.mongoCardsQuery,
      code: ChallengeCatalog.mongoCardsQuery.referenceJs,
      api: _FakeBackendWorkerApi('[{"topic":"Recall","intervalDays":1}]'),
      baseUrl: 'http://localhost:4000',
      token: 'tok',
    );
    expect(mongoRes.every((r) => r.passed), isTrue);

    final offlineRes = await RecallCheckEvaluator.evaluateBackend(
      challenge: ChallengeCatalog.expressEndpoint,
      code: ChallengeCatalog.expressEndpoint.referenceJs,
      api: _FakeBackendWorkerApi(''),
    );
    expect(offlineRes.every((r) => !r.passed), isTrue);
    expect(RecallCheckEvaluator.backendLimitNote, contains('simulated'));
  });

  test('All challenges provide Easy (blanks), Medium (skeleton), and Hard (empty) starters', () {
    for (final challenge in ChallengeCatalog.all) {
      final easy = challenge.starterFor(RecallLevel.easy);
      final medium = challenge.starterFor(RecallLevel.medium);
      final hard = challenge.starterFor(RecallLevel.hard);

      if (challenge.kind == ChallengeKind.web) {
        expect(easy.html.contains('___'), isTrue);
        expect(medium.html.trim(), isNotEmpty);
      } else {
        expect(easy.js.contains('___'), isTrue);
        expect(medium.js.trim(), isNotEmpty);
      }
      expect(hard.html, isEmpty);
      expect(hard.css, isEmpty);
      expect(hard.js, isEmpty);
    }
  });

  testWidgets('RecallScreen switches recall levels and runs optional timer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          progressStorageProvider.overrideWithValue(_MemProgressStorage()),
          sessionStorageProvider.overrideWithValue(_MemSessionStorage()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const RecallScreen(targetId: 'navbar'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Default is Hard (empty) and Timer: Off
    var editor = tester.widget<CodeMirrorEditor>(find.byType(CodeMirrorEditor));
    expect(editor.initialCode, isEmpty);
    expect(find.text('Timer: Off'), findsOneWidget);

    // Switch to Easy -> fill-in-the-blanks starter
    await tester.tap(find.byKey(const Key('level-easy')));
    await tester.pumpAndSettle();
    editor = tester.widget<CodeMirrorEditor>(find.byType(CodeMirrorEditor));
    expect(editor.initialCode, contains('___'));

    // Switch to Medium -> starter skeleton
    await tester.tap(find.byKey(const Key('level-medium')));
    await tester.pumpAndSettle();
    editor = tester.widget<CodeMirrorEditor>(find.byType(CodeMirrorEditor));
    expect(editor.initialCode, contains('TODO'));

    // Enable optional timer, advance 1s, then turn off
    await tester.tap(find.byKey(const Key('timer-toggle')));
    await tester.pump();
    expect(find.text('05:00'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('04:59'), findsOneWidget);

    await tester.tap(find.byKey(const Key('timer-toggle')));
    await tester.pump();
    expect(find.text('Timer: Off'), findsOneWidget);
  });


  testWidgets('ResultScreen displays check counts and code comparison', (
    WidgetTester tester,
  ) async {
    final challenge = ChallengeCatalog.responsiveNavbar;
    final submission = RecallSubmission(
      challenge: challenge,
      userHtml: '<nav><a href="#">Logo</a></nav>',
      userCss: '',
      userJs: '',
      results: [
        CheckResult(check: challenge.checks[0], passed: true),
        CheckResult(check: challenge.checks[1], passed: true),
        CheckResult(check: challenge.checks[2], passed: false),
        CheckResult(check: challenge.checks[3], passed: false),
        CheckResult(check: challenge.checks[4], passed: false),
      ],
    );

    final container = ProviderContainer();
    addTearDown(container.dispose);
    container
        .read(latestRecallSubmissionProvider.notifier)
        .setSubmission(submission);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ResultScreen(targetId: 'navbar'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 / 5 checks passed'), findsOneWidget);
    expect(find.text('YOUR CODE VS ORIGINAL'), findsOneWidget);
    expect(find.text('Contains a <nav> element'), findsOneWidget);
    expect(
      find.text('Note: Different code can still be correct if all checks pass.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('line-diff-0')), findsOneWidget);
    expect(find.text('+ Yours'), findsOneWidget);
    expect(find.text('- Reference'), findsOneWidget);

    // Switch to style.css tab and verify per-file diff updates
    await tester.tap(find.text('style.css'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('line-diff-1')), findsOneWidget);
  });

  test('computeLineDiff marks matching, user-only, and reference-only lines', () {
    final diff = computeLineDiff(
      '<nav>\n  <span>Custom</span>\n</nav>',
      '<nav>\n  <a href="#">Logo</a>\n</nav>',
    );
    expect(diff.map((d) => d.op).toList(), [
      DiffOp.same,
      DiffOp.userOnly,
      DiffOp.referenceOnly,
      DiffOp.same,
    ]);
    expect(diff[1].text, '  <span>Custom</span>');
    expect(diff[2].text, '  <a href="#">Logo</a>');
  });
}
