import '../../../shared/models/lesson.dart';

/// Offline catalog covering Dart, Flutter, HTML/CSS, JavaScript, React, Node, Express, MongoDB.
abstract final class LessonCatalog {
  static const List<Lesson> all = [
    Lesson(
      id: 'html-semantic-nav',
      trackId: 'html-css',
      trackTitle: 'HTML & CSS',
      category: 'mern',
      title: 'Semantic Navbar & Flexbox',
      explanation:
          'Use <nav> for primary navigation links and Flexbox (display: flex; justify-content: space-between) to align a logo and links cleanly.',
      example:
          '<nav class="nav">\n  <a class="logo" href="#">Brand</a>\n  <ul class="links">\n    <li><a href="#home">Home</a></li>\n  </ul>\n</nav>',
      exercise: 'Create a <nav> with a logo and 3 links aligned horizontally.',
      recallCheck: LessonRecallCheck(
        question: 'Which HTML element semantically represents primary navigation?',
        options: ['<div class="nav">', '<nav>', '<header>', '<section>'],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'js-dom-events',
      trackId: 'javascript',
      trackTitle: 'JavaScript',
      category: 'mern',
      title: 'DOM Selection & Click Events',
      explanation:
          'Use document.querySelector() to select an element and addEventListener("click", ...) to toggle UI state like mobile menus.',
      example:
          'const btn = document.querySelector(".menu-btn");\nbtn.addEventListener("click", () => {\n  nav.classList.toggle("open");\n});',
      exercise: 'Toggle an "open" class on .nav-links when .menu-btn is clicked.',
      recallCheck: LessonRecallCheck(
        question: 'Which method toggles a CSS class on an element?',
        options: [
          'element.classList.toggle("open")',
          'element.toggleClass("open")',
          'element.style.toggle("open")',
          'element.className.switch("open")',
        ],
        correctIndex: 0,
      ),
    ),
    Lesson(
      id: 'dart-null-safety',
      trackId: 'dart',
      trackTitle: 'Dart',
      category: 'flutter',
      title: 'Null Safety & Async/Await',
      explanation:
          'Dart enforces sound null safety: non-nullable types cannot hold null unless marked with ?. Use async/await with Future<T> for async work.',
      example:
          'Future<String> fetchName(String? id) async {\n  if (id == null) return "Guest";\n  return "User \$id";\n}',
      exercise: 'Write a null-safe function returning a fallback when input is null.',
      recallCheck: LessonRecallCheck(
        question: 'What does the ?? operator do in Dart?',
        options: [
          'Throws an exception on null',
          'Returns the right-hand value if the left-hand side is null',
          'Checks type equality',
          'Awaits a Future',
        ],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'flutter-riverpod-state',
      trackId: 'flutter',
      trackTitle: 'Flutter',
      category: 'flutter',
      title: 'Widgets & Riverpod State',
      explanation:
          'ConsumerWidget lets a widget watch Riverpod providers with ref.watch() so the UI rebuilds automatically when state changes.',
      example:
          'class CounterView extends ConsumerWidget {\n  @override\n  Widget build(BuildContext context, WidgetRef ref) {\n    return Text("\${ref.watch(countProvider)}");\n  }\n}',
      exercise: 'Build a ConsumerWidget that reads a counter provider.',
      recallCheck: LessonRecallCheck(
        question: 'Inside build(), which method subscribes a widget to updates?',
        options: ['ref.read()', 'ref.watch()', 'ref.listenOnce()', 'ref.get()'],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'react-hooks-state',
      trackId: 'react',
      trackTitle: 'React',
      category: 'mern',
      title: 'Components & useState',
      explanation:
          'React functional components return JSX and manage local state with the useState hook.',
      example:
          'const [open, setOpen] = useState(false);\nreturn (\n  <button onClick={() => setOpen(!open)}>\n    {open ? "Close" : "Menu"}\n  </button>\n);',
      exercise: 'Create a toggle button component using useState.',
      recallCheck: LessonRecallCheck(
        question: 'What does useState(false) return?',
        options: [
          'A boolean only',
          'An array [stateValue, setterFunction]',
          'A Promise',
          'A DOM node',
        ],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'node-async-fs',
      trackId: 'node',
      trackTitle: 'Node.js',
      category: 'mern',
      title: 'Modules & Async File I/O',
      explanation:
          'Node.js runs JavaScript on the server with non-blocking I/O APIs like fs/promises.',
      example:
          'import { readFile } from "node:fs/promises";\nconst data = await readFile("config.json", "utf8");',
      exercise: 'Read a JSON file asynchronously using fs/promises.',
      recallCheck: LessonRecallCheck(
        question: 'Why does Node prefer non-blocking async I/O?',
        options: [
          'So the single event loop can handle other requests while waiting',
          'Because JSON.parse is async',
          'To bypass HTTP headers',
          'To disable garbage collection',
        ],
        correctIndex: 0,
      ),
    ),
    Lesson(
      id: 'express-middleware',
      trackId: 'express',
      trackTitle: 'Express',
      category: 'mern',
      title: 'REST Routes & Auth Middleware',
      explanation:
          'Express middleware inspects (req, res, next) to authenticate requests or validate payloads before route handlers run.',
      example:
          'app.get("/projects", requireAuth, (req, res) => {\n  res.json({ ok: true });\n});',
      exercise: 'Write middleware that rejects requests missing a Bearer token.',
      recallCheck: LessonRecallCheck(
        question: 'What must middleware call to pass control to the next handler?',
        options: ['res.continue()', 'next()', 'req.forward()', 'return true'],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'mongo-indexes',
      trackId: 'mongodb',
      trackTitle: 'MongoDB',
      category: 'mern',
      title: 'Schemas, Queries & Indexes',
      explanation:
          'MongoDB stores JSON-like documents. Compound indexes like { userId: 1, clientId: 1 } speed up per-user queries and enforce uniqueness.',
      example:
          'projectSchema.index({ userId: 1, clientId: 1 }, { unique: true });',
      exercise: 'Query projects owned by req.user.id sorted newest-first.',
      recallCheck: LessonRecallCheck(
        question: 'Which Mongoose method sorts newest-first by updatedAt?',
        options: [
          '.sort({ updatedAt: -1 })',
          '.sort({ updatedAt: 1 })',
          '.orderBy("updatedAt")',
          '.latest("updatedAt")',
        ],
        correctIndex: 0,
      ),
    ),
  ];

  static Lesson byId(String? id) {
    return all.firstWhere((l) => l.id == id, orElse: () => all.first);
  }
}
