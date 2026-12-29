export const LEARNING_PATHS = [
  {
    id: 'html-css',
    title: 'HTML & CSS',
    track: 'mern',
    lessons: [
      {
        id: 'html-semantic-nav',
        title: 'Semantic Navbar & Flexbox',
        explanation:
          'Use <nav> for primary navigation links and Flexbox (display: flex; justify-content: space-between) to align a logo and links cleanly.',
        example:
          '<nav class="nav">\n  <a class="logo" href="#">Brand</a>\n  <ul class="links"><li><a href="#home">Home</a></li></ul>\n</nav>',
        exercise: 'Create a <nav> with a logo and 3 links aligned horizontally.',
        recallCheck: {
          question: 'Which HTML element semantically represents a primary navigation section?',
          options: ['<div class="nav">', '<nav>', '<header>', '<section>'],
          correctIndex: 1,
        },
      },
    ],
  },
  {
    id: 'javascript',
    title: 'JavaScript',
    track: 'mern',
    lessons: [
      {
        id: 'js-dom-events',
        title: 'DOM Selection & Click Events',
        explanation:
          'Use document.querySelector() to grab an element and addEventListener("click", ...) to toggle state such as mobile menu visibility.',
        example:
          'const btn = document.querySelector(".menu-btn");\nbtn.addEventListener("click", () => nav.classList.toggle("open"));',
        exercise: 'Toggle an "open" class on .nav-links when .menu-btn is clicked.',
        recallCheck: {
          question: 'Which method toggles a CSS class on an element?',
          options: [
            'element.classList.toggle("open")',
            'element.toggleClass("open")',
            'element.style.toggle("open")',
            'element.className.switch("open")',
          ],
          correctIndex: 0,
        },
      },
    ],
  },
  {
    id: 'dart',
    title: 'Dart',
    track: 'flutter',
    lessons: [
      {
        id: 'dart-null-safety',
        title: 'Null Safety & Async/Await',
        explanation:
          'Dart enforces sound null safety: non-nullable types cannot hold null unless marked with ?. Use async/await with Future<T> for asynchronous work.',
        example:
          'Future<String> fetchName(String? id) async {\n  if (id == null) return "Guest";\n  return "User $id";\n}',
        exercise: 'Write a null-safe function that returns a fallback when input is null.',
        recallCheck: {
          question: 'What does the ?? operator do in Dart?',
          options: [
            'Throws an exception on null',
            'Returns the right-hand value if the left-hand side is null',
            'Checks type equality',
            'Awaits a Future',
          ],
          correctIndex: 1,
        },
      },
    ],
  },
  {
    id: 'flutter',
    title: 'Flutter',
    track: 'flutter',
    lessons: [
      {
        id: 'flutter-riverpod-state',
        title: 'Widgets & Riverpod State',
        explanation:
          'ConsumerWidget lets a widget watch Riverpod providers with ref.watch() so the UI rebuilds automatically when state changes.',
        example:
          'class CounterView extends ConsumerWidget {\n  Widget build(BuildContext context, WidgetRef ref) => Text("${ref.watch(countProvider)}");\n}',
        exercise: 'Build a ConsumerWidget that reads a counter provider.',
        recallCheck: {
          question: 'Inside build(), which method subscribes a widget to provider updates?',
          options: ['ref.read()', 'ref.watch()', 'ref.listenOnce()', 'ref.get()'],
          correctIndex: 1,
        },
      },
    ],
  },
  {
    id: 'react',
    title: 'React',
    track: 'mern',
    lessons: [
      {
        id: 'react-hooks-state',
        title: 'Components & useState',
        explanation:
          'React functional components return JSX and manage local state with the useState hook.',
        example:
          'const [open, setOpen] = useState(false);\nreturn <button onClick={() => setOpen(!open)}>{open ? "Close" : "Menu"}</button>;',
        exercise: 'Create a toggle button component using useState.',
        recallCheck: {
          question: 'What does useState(false) return?',
          options: [
            'A boolean only',
            'An array [stateValue, setterFunction]',
            'A Promise',
            'A DOM node',
          ],
          correctIndex: 1,
        },
      },
    ],
  },
  {
    id: 'node',
    title: 'Node.js',
    track: 'mern',
    lessons: [
      {
        id: 'node-async-fs',
        title: 'Modules & Async File I/O',
        explanation:
          'Node.js runs JavaScript on the server with non-blocking I/O APIs like fs/promises.',
        example:
          'import { readFile } from "node:fs/promises";\nconst data = await readFile("config.json", "utf8");',
        exercise: 'Read a JSON file asynchronously using fs/promises.',
        recallCheck: {
          question: 'Why does Node prefer non-blocking async I/O?',
          options: [
            'So the single event loop can handle other requests while waiting',
            'Because JSON.parse is async',
            'To bypass HTTP headers',
            'To disable garbage collection',
          ],
          correctIndex: 0,
        },
      },
    ],
  },
  {
    id: 'express',
    title: 'Express',
    track: 'mern',
    lessons: [
      {
        id: 'express-middleware',
        title: 'REST Routes & Auth Middleware',
        explanation:
          'Express middleware functions inspect (req, res, next) to authenticate requests or validate payloads before route handlers run.',
        example:
          'app.get("/projects", requireAuth, (req, res) => res.json({ ok: true }));',
        exercise: 'Write middleware that rejects requests missing a Bearer token.',
        recallCheck: {
          question: 'What must middleware call to pass control to the next handler?',
          options: ['res.continue()', 'next()', 'req.forward()', 'return true'],
          correctIndex: 1,
        },
      },
    ],
  },
  {
    id: 'mongodb',
    title: 'MongoDB',
    track: 'mern',
    lessons: [
      {
        id: 'mongo-indexes',
        title: 'Schemas, Queries & Indexes',
        explanation:
          'MongoDB stores JSON-like documents. Compound indexes like { userId: 1, clientId: 1 } speed up per-user queries and enforce uniqueness.',
        example:
          'projectSchema.index({ userId: 1, clientId: 1 }, { unique: true });',
        exercise: 'Query all projects owned by req.user.id sorted by updatedAt descending.',
        recallCheck: {
          question: 'Which Mongoose method sorts newest-first by updatedAt?',
          options: [
            '.sort({ updatedAt: -1 })',
            '.sort({ updatedAt: 1 })',
            '.orderBy("updatedAt")',
            '.latest("updatedAt")',
          ],
          correctIndex: 0,
        },
      },
    ],
  },
];
