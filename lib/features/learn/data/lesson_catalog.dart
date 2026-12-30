import '../../../shared/models/challenge.dart';
import '../../../shared/models/lesson.dart';

/// Metadata for a course track in [LessonCatalog].
class CourseTrack {
  const CourseTrack({
    required this.id,
    required this.title,
    required this.category,
    required this.subtitle,
    required this.chapters,
  });

  final String id;
  final String title;
  final String category;
  final String subtitle;
  final List<Lesson> chapters;
}

/// Offline catalog covering full multi-chapter courses for:
/// HTML & CSS, JavaScript, Dart, Flutter, React, Node.js, Express, MongoDB.
abstract final class LessonCatalog {
  static const List<Lesson> all = [
    // =========================================================================
    // COURSE 1: HTML & CSS (4 Chapters)
    // =========================================================================
    Lesson(
      id: 'html-semantic-nav',
      trackId: 'html-css',
      trackTitle: 'HTML & CSS',
      category: 'mern',
      chapterNumber: 1,
      chapterTitle: 'Semantic HTML & Flexbox',
      challengeId: 'navbar',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['nav', 'flex', 'header', 'semantic'],
      title: 'Semantic Navbar & Flexbox',
      explanation:
          'Use semantic tags like <nav>, <header>, <main>, and <footer> so browsers and screen readers understand page structure. Combine <nav> with Flexbox (display: flex; justify-content: space-between; align-items: center) to align a logo and links cleanly.',
      example:
          '<nav class="nav">\n  <a class="logo" href="#">Brand</a>\n  <ul class="links">\n    <li><a href="#home">Home</a></li>\n    <li><a href="#docs">Docs</a></li>\n  </ul>\n</nav>',
      exercise: 'Create a <nav> with a logo and 3 links aligned horizontally.',
      recallCheck: LessonRecallCheck(
        question: 'Which HTML element semantically represents primary navigation?',
        options: ['<div class="nav">', '<nav>', '<header>', '<section>'],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'html-css-box-model',
      trackId: 'html-css',
      trackTitle: 'HTML & CSS',
      category: 'mern',
      chapterNumber: 2,
      chapterTitle: 'Box Model & Selectors',
      challengeId: 'login-form',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['box-sizing', 'padding', 'margin', 'form'],
      title: 'CSS Box Model & Form Inputs',
      explanation:
          'Every HTML element is a rectangular box made of content, padding, border, and margin. Setting box-sizing: border-box ensures padding and border stay inside the declared width.',
      example:
          '* { box-sizing: border-box; }\n.card {\n  width: 320px;\n  padding: 16px;\n  border: 2px solid #27324a;\n  margin: 12px auto;\n}',
      exercise: 'Build a centered form card using border-box, padding, and clear input borders.',
      recallCheck: LessonRecallCheck(
        question: 'What does box-sizing: border-box include in an element\'s width?',
        options: [
          'Only the text content',
          'Content, padding, and border',
          'Margin and border only',
          'Only margin',
        ],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'html-css-grid',
      trackId: 'html-css',
      trackTitle: 'HTML & CSS',
      category: 'mern',
      chapterNumber: 3,
      chapterTitle: 'CSS Grid Layouts',
      challengeId: 'card-grid',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['grid', 'grid-template-columns', 'gap', 'card'],
      title: 'Responsive CSS Grid Cards',
      explanation:
          'CSS Grid lets you build 2D row-and-column layouts with display: grid and grid-template-columns. Using repeat(auto-fit, minmax(220px, 1fr)) creates responsive card grids automatically.',
      example:
          '.grid {\n  display: grid;\n  grid-template-columns: repeat(3, 1fr);\n  gap: 16px;\n}',
      exercise: 'Arrange 3 feature cards in a 3-column CSS Grid with 16px gap.',
      recallCheck: LessonRecallCheck(
        question: 'Which CSS property defines the column tracks in a Grid container?',
        options: [
          'flex-direction',
          'grid-template-columns',
          'column-wrap',
          'align-content',
        ],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'html-css-responsive',
      trackId: 'html-css',
      trackTitle: 'HTML & CSS',
      category: 'mern',
      chapterNumber: 4,
      chapterTitle: 'Media Queries & Transitions',
      challengeId: 'navbar',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['@media', 'transition', 'hover', 'responsive'],
      title: 'Media Queries & Smooth Transitions',
      explanation:
          'Media queries (@media (max-width: 640px)) adapt layouts to mobile screens, while CSS transitions animate property changes smoothly on hover or class toggle.',
      example:
          '.btn { transition: transform 0.2s ease; }\n.btn:hover { transform: translateY(-2px); }\n@media (max-width: 640px) {\n  .grid { grid-template-columns: 1fr; }\n}',
      exercise: 'Stack a multi-column layout into 1 column below 640px.',
      recallCheck: LessonRecallCheck(
        question: 'Which CSS at-rule applies styles only when the viewport is 640px or narrower?',
        options: [
          '@viewport (max: 640px)',
          '@media (max-width: 640px)',
          '@screen <= 640px',
          '@responsive (640px)',
        ],
        correctIndex: 1,
      ),
    ),

    // =========================================================================
    // COURSE 2: JAVASCRIPT (4 Chapters)
    // =========================================================================
    Lesson(
      id: 'js-variables-functions',
      trackId: 'javascript',
      trackTitle: 'JavaScript',
      category: 'mern',
      chapterNumber: 1,
      chapterTitle: 'Variables & Functions',
      challengeId: 'login-form',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['const', 'let', 'function', 'validation'],
      title: 'Scope, const/let & Arrow Functions',
      explanation:
          'Prefer const for bindings that are not reassigned and let when reassignment is needed. Arrow functions provide concise syntax and lexically bind `this`.',
      example:
          'const greet = (name = "Developer") => `Hello, \${name}!`;\nconsole.log(greet("CodeRecall"));',
      exercise: 'Write a validateEmail(email) arrow function that checks for "@" and ".".',
      recallCheck: LessonRecallCheck(
        question: 'When should you use const instead of let in JavaScript?',
        options: [
          'Only for numbers',
          'Whenever the variable binding will not be reassigned',
          'Only inside classes',
          'When you want global scope',
        ],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'js-arrays-objects',
      trackId: 'javascript',
      trackTitle: 'JavaScript',
      category: 'mern',
      chapterNumber: 2,
      chapterTitle: 'Arrays, Objects & ES6+',
      challengeId: 'todo-list',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['map', 'filter', 'destructuring', 'spread'],
      title: 'Array Methods & Destructuring',
      explanation:
          'Use .map(), .filter(), and .reduce() to transform data without mutating the original array. Object and array destructuring unpack values cleanly.',
      example:
          'const active = tasks.filter(t => !t.done);\nconst titles = active.map(({ title }) => title);',
      exercise: 'Filter completed tasks from an array and map them to their titles.',
      recallCheck: LessonRecallCheck(
        question: 'Which Array method returns a new array containing only items that pass a test?',
        options: ['.forEach()', '.filter()', '.find()', '.push()'],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'js-dom-events',
      trackId: 'javascript',
      trackTitle: 'JavaScript',
      category: 'mern',
      chapterNumber: 3,
      chapterTitle: 'DOM & Event Listeners',
      challengeId: 'modal',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['querySelector', 'addEventListener', 'classList', 'click'],
      title: 'DOM Selection & Click Events',
      explanation:
          'Use document.querySelector() to select an element and addEventListener("click", ...) to toggle UI state like mobile menus or modals.',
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
      id: 'js-async-fetch',
      trackId: 'javascript',
      trackTitle: 'JavaScript',
      category: 'mern',
      chapterNumber: 4,
      chapterTitle: 'Async JS & Fetch API',
      challengeId: 'tabs',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['async', 'await', 'fetch', 'try/catch'],
      title: 'Promises, async/await & Fetch',
      explanation:
          'Async functions pause at await until a Promise settles. Wrap await fetch(...) in try/catch and check response.ok before calling response.json().',
      example:
          'async function loadUser(id) {\n  const res = await fetch(`/api/users/\${id}`);\n  if (!res.ok) throw new Error("Request failed");\n  return res.json();\n}',
      exercise: 'Fetch JSON from an endpoint with async/await and handle non-OK responses.',
      recallCheck: LessonRecallCheck(
        question: 'What does an async function always return?',
        options: ['undefined', 'A Promise', 'A JSON string', 'An Event'],
        correctIndex: 1,
      ),
    ),

    // =========================================================================
    // COURSE 3: DART (4 Chapters)
    // =========================================================================
    Lesson(
      id: 'dart-null-safety',
      trackId: 'dart',
      trackTitle: 'Dart',
      category: 'flutter',
      chapterNumber: 1,
      chapterTitle: 'Null Safety & Types',
      challengeId: 'flutter-card',
      practiceKind: ChallengeKind.flutter,
      practiceKeywords: ['String?', '??', 'final', 'late'],
      title: 'Null Safety & Async/Await',
      explanation:
          'Dart enforces sound null safety: non-nullable types cannot hold null unless marked with ?. Use ?? for fallbacks and async/await with Future<T> for async work.',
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
      id: 'dart-collections-functions',
      trackId: 'dart',
      trackTitle: 'Dart',
      category: 'flutter',
      chapterNumber: 2,
      chapterTitle: 'Collections & Functions',
      challengeId: 'flutter-card',
      practiceKind: ChallengeKind.flutter,
      practiceKeywords: ['List', 'Map', 'named parameters', 'required'],
      title: 'Lists, Maps & Named Parameters',
      explanation:
          'Dart supports List<T>, Set<T>, and Map<K, V> with collection-if and spread (...). Named parameters with required make Flutter widget constructors readable.',
      example:
          'void logTask({required String title, bool done = false}) {\n  print("\$title: \$done");\n}',
      exercise: 'Create a function with required named parameters and filter a List<String>.',
      recallCheck: LessonRecallCheck(
        question: 'How do you mark a named parameter as mandatory in Dart?',
        options: ['mandatory', 'required', '@NotNull', 'const'],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'dart-oop-classes',
      trackId: 'dart',
      trackTitle: 'Dart',
      category: 'flutter',
      chapterNumber: 3,
      chapterTitle: 'Classes, Constructors & Mixins',
      challengeId: 'flutter-card',
      practiceKind: ChallengeKind.flutter,
      practiceKeywords: ['class', 'const constructor', 'extends', 'mixin'],
      title: 'Classes, Const Constructors & Mixins',
      explanation:
          'Dart classes use concise initializing formals (this.name), const constructors for immutable objects, and mixins (`with`) to share behavior across hierarchies.',
      example:
          'class LessonItem {\n  const LessonItem({required this.id, required this.title});\n  final String id;\n  final String title;\n}',
      exercise: 'Define an immutable class with a const constructor and final fields.',
      recallCheck: LessonRecallCheck(
        question: 'Why are const constructors common in Dart & Flutter?',
        options: [
          'They allow compile-time canonicalized immutable instances',
          'They make all fields mutable',
          'They automatically convert objects to JSON',
          'They bypass type checking',
        ],
        correctIndex: 0,
      ),
    ),
    Lesson(
      id: 'dart-streams-futures',
      trackId: 'dart',
      trackTitle: 'Dart',
      category: 'flutter',
      chapterNumber: 4,
      chapterTitle: 'Futures & Streams',
      challengeId: 'flutter-riverpod',
      practiceKind: ChallengeKind.flutter,
      practiceKeywords: ['Future', 'Stream', 'async*', 'yield'],
      title: 'Futures, Streams & Error Handling',
      explanation:
          'A Future<T> produces a single async value, while a Stream<T> emits a sequence of values over time. Use async*/yield to produce streams and await for to consume them.',
      example:
          'Stream<int> countStream(int max) async* {\n  for (var i = 1; i <= max; i++) {\n    yield i;\n  }\n}',
      exercise: 'Write an async* generator that yields numbers 1 to 3.',
      recallCheck: LessonRecallCheck(
        question: 'Which keyword emits a value from an async* Stream generator?',
        options: ['return', 'emit', 'yield', 'await'],
        correctIndex: 2,
      ),
    ),

    // =========================================================================
    // COURSE 4: FLUTTER (5 Chapters)
    // =========================================================================
    Lesson(
      id: 'flutter-widgets-basics',
      trackId: 'flutter',
      trackTitle: 'Flutter',
      category: 'flutter',
      chapterNumber: 1,
      chapterTitle: 'Widgets & Widget Tree',
      challengeId: 'flutter-card',
      practiceKind: ChallengeKind.flutter,
      practiceKeywords: ['StatelessWidget', 'StatefulWidget', 'Widget build', 'Scaffold'],
      title: 'Widgets: Stateless vs Stateful',
      explanation:
          'In Flutter, everything is a widget. StatelessWidget renders immutable UI from its constructor inputs, while StatefulWidget holds mutable State and calls setState() to trigger rebuilds of its build(BuildContext context) method.',
      example:
          'class GreetingCard extends StatelessWidget {\n  const GreetingCard({super.key, required this.name});\n  final String name;\n\n  @override\n  Widget build(BuildContext context) {\n    return Card(child: Padding(padding: const EdgeInsets.all(16), child: Text("Hi, \$name")));\n  }\n}',
      exercise:
          'Build a StatelessWidget or StatefulWidget with Scaffold, AppBar, and a Card displaying text and a button.',
      recallCheck: LessonRecallCheck(
        question: 'Which method must you call inside a StatefulWidget to schedule a UI rebuild?',
        options: ['rebuild()', 'setState(() { ... })', 'updateWidget()', 'refresh()'],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'flutter-layout-widgets',
      trackId: 'flutter',
      trackTitle: 'Flutter',
      category: 'flutter',
      chapterNumber: 2,
      chapterTitle: 'Layout Widgets',
      challengeId: 'flutter-card',
      practiceKind: ChallengeKind.flutter,
      practiceKeywords: ['Column', 'Row', 'Expanded', 'SizedBox', 'Padding'],
      title: 'Column, Row, Expanded & Stack',
      explanation:
          'Use Column for vertical stacks and Row for horizontal layouts. Wrap children in Expanded or Flexible to share remaining space without overflow, and use SizedBox or Padding for spacing.',
      example:
          'Row(\n  children: [\n    const Icon(Icons.code),\n    const SizedBox(width: 8),\n    Expanded(child: Text("Flutter Layout")),\n  ],\n)',
      exercise: 'Create a Column containing a Row with an Icon and an Expanded Text widget.',
      recallCheck: LessonRecallCheck(
        question: 'Which widget makes a child fill remaining available space inside a Row or Column?',
        options: ['Container', 'Expanded', 'Center', 'Align'],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'flutter-lists-cards',
      trackId: 'flutter',
      trackTitle: 'Flutter',
      category: 'flutter',
      chapterNumber: 3,
      chapterTitle: 'Lists, Cards & Material UI',
      challengeId: 'flutter-card',
      practiceKind: ChallengeKind.flutter,
      practiceKeywords: ['ListView.builder', 'Card', 'ListTile', 'ElevatedButton'],
      title: 'ListView.builder, Cards & Buttons',
      explanation:
          'ListView.builder lazily builds only the visible items on screen, making long lists fast. Pair it with Card, ListTile, and ElevatedButton for clean Material screens.',
      example:
          'ListView.builder(\n  itemCount: items.length,\n  itemBuilder: (context, i) => Card(child: ListTile(title: Text(items[i]))),\n)',
      exercise: 'Render a scrollable list of Card items using ListView.builder.',
      recallCheck: LessonRecallCheck(
        question: 'Why is ListView.builder preferred over ListView(children: [...]) for large lists?',
        options: [
          'It creates items lazily only when scrolled into view',
          'It automatically fetches data from an API',
          'It disables scrolling',
          'It only works with StatefulWidget',
        ],
        correctIndex: 0,
      ),
    ),
    Lesson(
      id: 'flutter-riverpod-state',
      trackId: 'flutter',
      trackTitle: 'Flutter',
      category: 'flutter',
      chapterNumber: 4,
      chapterTitle: 'Riverpod State Management',
      challengeId: 'flutter-riverpod',
      practiceKind: ChallengeKind.flutter,
      practiceKeywords: ['ConsumerWidget', 'WidgetRef', 'ref.watch', 'ref.read'],
      title: 'Widgets & Riverpod State',
      explanation:
          'ConsumerWidget lets a widget watch Riverpod providers with ref.watch() so the UI rebuilds automatically when state changes. Use ref.read() inside button callbacks.',
      example:
          'class CounterView extends ConsumerWidget {\n  @override\n  Widget build(BuildContext context, WidgetRef ref) {\n    return Text("\${ref.watch(countProvider)}");\n  }\n}',
      exercise: 'Build a ConsumerWidget that watches a counter provider and increments it on tap.',
      recallCheck: LessonRecallCheck(
        question: 'Inside build(), which method subscribes a widget to updates?',
        options: ['ref.read()', 'ref.watch()', 'ref.listenOnce()', 'ref.get()'],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'flutter-navigation-forms',
      trackId: 'flutter',
      trackTitle: 'Flutter',
      category: 'flutter',
      chapterNumber: 5,
      chapterTitle: 'Navigation & Forms',
      challengeId: 'flutter-card',
      practiceKind: ChallengeKind.flutter,
      practiceKeywords: ['TextField', 'Form', 'TextEditingController', 'Navigator'],
      title: 'Forms, TextFields & Navigation',
      explanation:
          'Manage text input with TextEditingController or Form + TextFormField validators. Navigate between routes with GoRouter (context.push / context.go) or Navigator.',
      example:
          'TextFormField(\n  controller: _controller,\n  validator: (v) => (v == null || v.isEmpty) ? "Required" : null,\n)',
      exercise: 'Build a Form with a TextFormField validator and a submit ElevatedButton.',
      recallCheck: LessonRecallCheck(
        question: 'Which controller reads and updates text inside a TextField?',
        options: [
          'ScrollController',
          'TextEditingController',
          'AnimationController',
          'PageController',
        ],
        correctIndex: 1,
      ),
    ),

    // =========================================================================
    // COURSE 5: REACT - MERN (4 Chapters)
    // =========================================================================
    Lesson(
      id: 'react-components-props',
      trackId: 'react',
      trackTitle: 'React',
      category: 'mern',
      chapterNumber: 1,
      chapterTitle: 'Components, JSX & Props',
      challengeId: 'card-grid',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['JSX', 'props', 'component', 'function'],
      title: 'Functional Components & Props',
      explanation:
          'React components are JavaScript functions that accept a props object and return JSX. Always keep props read-only and compose small reusable components.',
      example:
          'function CourseCard({ title, chapters }) {\n  return <div className="card"><h3>{title}</h3><p>{chapters} chapters</p></div>;\n}',
      exercise: 'Create a reusable Card component accepting title and description props.',
      recallCheck: LessonRecallCheck(
        question: 'In React, how is data passed from a parent component to a child component?',
        options: ['Via props', 'Via global variables', 'Via SQL', 'Via CSS classes'],
        correctIndex: 0,
      ),
    ),
    Lesson(
      id: 'react-hooks-state',
      trackId: 'react',
      trackTitle: 'React',
      category: 'mern',
      chapterNumber: 2,
      chapterTitle: 'State & useState Hook',
      challengeId: 'tabs',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['useState', 'onClick', 'state', 'toggle'],
      title: 'Components & useState',
      explanation:
          'React functional components manage local interactive state with the useState hook. Calling the state setter schedules a re-render with the new value.',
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
      id: 'react-useeffect-fetch',
      trackId: 'react',
      trackTitle: 'React',
      category: 'mern',
      chapterNumber: 3,
      chapterTitle: 'useEffect & Data Fetching',
      challengeId: 'todo-list',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['useEffect', 'dependency array', 'fetch', 'cleanup'],
      title: 'Side Effects with useEffect',
      explanation:
          'useEffect runs side effects like API fetches or subscriptions after render. Pass a dependency array [] to run once on mount, or [id] to re-run when id changes.',
      example:
          'useEffect(() => {\n  fetch("/api/courses").then(r => r.json()).then(setCourses);\n}, []);',
      exercise: 'Fetch a list of courses inside useEffect on component mount.',
      recallCheck: LessonRecallCheck(
        question: 'What does passing an empty dependency array [] to useEffect do?',
        options: [
          'Runs the effect on every keystroke',
          'Runs the effect once after the initial mount',
          'Disables the component',
          'Throws a syntax error',
        ],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'react-lists-keys',
      trackId: 'react',
      trackTitle: 'React',
      category: 'mern',
      chapterNumber: 4,
      chapterTitle: 'Lists, Keys & Conditional UI',
      challengeId: 'todo-list',
      practiceKind: ChallengeKind.web,
      practiceKeywords: ['map', 'key', 'conditional', 'rendering'],
      title: 'Rendering Lists with Stable Keys',
      explanation:
          'Render arrays in JSX using .map() and give each item a stable, unique `key` prop (like item.id) so React can track insertions and deletions accurately.',
      example:
          'return (\n  <ul>\n    {items.map(item => <li key={item.id}>{item.name}</li>)}\n  </ul>\n);',
      exercise: 'Render a list of todo items with unique keys and an empty-state message.',
      recallCheck: LessonRecallCheck(
        question: 'Why should each item in a React .map() list have a unique key prop?',
        options: [
          'So React can identify which items changed, added, or were removed',
          'To style the element in CSS',
          'To sort the array alphabetically',
          'To store the item in localStorage',
        ],
        correctIndex: 0,
      ),
    ),

    // =========================================================================
    // COURSE 6: NODE.JS - MERN (3 Chapters)
    // =========================================================================
    Lesson(
      id: 'node-async-fs',
      trackId: 'node',
      trackTitle: 'Node.js',
      category: 'mern',
      chapterNumber: 1,
      chapterTitle: 'Modules & Async File I/O',
      challengeId: 'express-api',
      practiceKind: ChallengeKind.backend,
      backendLanguage: 'node',
      practiceKeywords: ['fs/promises', 'import', 'async', 'readFile'],
      title: 'Modules & Async File I/O',
      explanation:
          'Node.js runs JavaScript on the server with non-blocking I/O APIs like fs/promises. Prefer ES modules (`import`/`export`) and async/await over blocking *Sync calls.',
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
      id: 'node-event-loop',
      trackId: 'node',
      trackTitle: 'Node.js',
      category: 'mern',
      chapterNumber: 2,
      chapterTitle: 'Event Loop & Promises',
      challengeId: 'express-api',
      practiceKind: ChallengeKind.backend,
      backendLanguage: 'node',
      practiceKeywords: ['Event Loop', 'Promise.all', 'microtask', 'setTimeout'],
      title: 'Event Loop & Concurrent Promises',
      explanation:
          'Node\'s event loop processes microtasks (resolved Promises) before timer callbacks. Use Promise.all() to run independent async operations concurrently.',
      example:
          'const [users, posts] = await Promise.all([\n  fetchUsers(),\n  fetchPosts(),\n]);',
      exercise: 'Run two async tasks in parallel with Promise.all and log the combined result.',
      recallCheck: LessonRecallCheck(
        question: 'What does Promise.all([p1, p2]) do?',
        options: [
          'Runs p1 and p2 sequentially one after another',
          'Resolves when all promises resolve, or rejects if any rejects',
          'Returns only the fastest promise',
          'Cancels p2 if p1 finishes',
        ],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'node-http-env',
      trackId: 'node',
      trackTitle: 'Node.js',
      category: 'mern',
      chapterNumber: 3,
      chapterTitle: 'HTTP & Environment Config',
      challengeId: 'express-api',
      practiceKind: ChallengeKind.backend,
      backendLanguage: 'node',
      practiceKeywords: ['process.env', 'PORT', 'JSON.stringify', 'statusCode'],
      title: 'Environment Variables & JSON APIs',
      explanation:
          'Store secrets and configuration in process.env instead of hardcoding them. Always validate required env vars at startup and serialize JSON responses cleanly.',
      example:
          'const port = Number(process.env.PORT || 4000);\nconsole.log(JSON.stringify({ ok: true, port }));',
      exercise: 'Read config from process.env with a safe default and print a JSON status object.',
      recallCheck: LessonRecallCheck(
        question: 'Where should API keys and database URIs be stored in a Node.js app?',
        options: [
          'Hardcoded in frontend Dart files',
          'In environment variables (process.env)',
          'Inside CSS comments',
          'In package.json scripts',
        ],
        correctIndex: 1,
      ),
    ),

    // =========================================================================
    // COURSE 7: EXPRESS - MERN (3 Chapters)
    // =========================================================================
    Lesson(
      id: 'express-routing-json',
      trackId: 'express',
      trackTitle: 'Express',
      category: 'mern',
      chapterNumber: 1,
      chapterTitle: 'REST Routes & Params',
      challengeId: 'express-api',
      practiceKind: ChallengeKind.backend,
      backendLanguage: 'express',
      practiceKeywords: ['app.get', 'req.params', 'res.status', 'res.json'],
      title: 'REST Routes, Params & JSON',
      explanation:
          'Express maps HTTP verbs (GET, POST, PUT, DELETE) to route handlers. Read URL parameters from req.params, query strings from req.query, and send responses with res.status(code).json(data).',
      example:
          'app.get("/api/items/:id", (req, res) => {\n  res.status(200).json({ id: req.params.id, items: ["a"] });\n});',
      exercise: 'Create a GET route returning status 200 and a JSON payload with items.',
      recallCheck: LessonRecallCheck(
        question: 'Where are dynamic URL route parameters like :id stored in Express?',
        options: ['req.headers', 'req.params', 'res.locals', 'req.cookies'],
        correctIndex: 1,
      ),
    ),
    Lesson(
      id: 'express-middleware',
      trackId: 'express',
      trackTitle: 'Express',
      category: 'mern',
      chapterNumber: 2,
      chapterTitle: 'Auth & Middleware',
      challengeId: 'express-api',
      practiceKind: ChallengeKind.backend,
      backendLanguage: 'express',
      practiceKeywords: ['middleware', 'next()', 'Authorization', '401'],
      title: 'REST Routes & Auth Middleware',
      explanation:
          'Express middleware inspects (req, res, next) to authenticate requests or validate payloads before route handlers run. Return 401 when a Bearer token is missing.',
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
      id: 'express-error-validation',
      trackId: 'express',
      trackTitle: 'Express',
      category: 'mern',
      chapterNumber: 3,
      chapterTitle: 'Validation & Error Handling',
      challengeId: 'express-api',
      practiceKind: ChallengeKind.backend,
      backendLanguage: 'express',
      practiceKeywords: ['400', 'error middleware', 'req.body', 'express.json'],
      title: 'Payload Validation & Error Middleware',
      explanation:
          'Use express.json() to parse JSON bodies, validate fields early with 400 Bad Request, and centralize unexpected failures in a 4-argument (err, req, res, next) handler.',
      example:
          'app.use((err, _req, res, _next) => {\n  res.status(500).json({ error: err.message });\n});',
      exercise: 'Validate req.body.title in a POST route and return 400 if empty.',
      recallCheck: LessonRecallCheck(
        question: 'How many parameters does an Express error-handling middleware function take?',
        options: ['2 (req, res)', '3 (req, res, next)', '4 (err, req, res, next)', '1 (err)'],
        correctIndex: 2,
      ),
    ),

    // =========================================================================
    // COURSE 8: MONGODB - MERN (3 Chapters)
    // =========================================================================
    Lesson(
      id: 'mongo-schemas-models',
      trackId: 'mongodb',
      trackTitle: 'MongoDB',
      category: 'mern',
      chapterNumber: 1,
      chapterTitle: 'Documents & Schemas',
      challengeId: 'mongo-query',
      practiceKind: ChallengeKind.backend,
      backendLanguage: 'mongodb',
      practiceKeywords: ['Schema', 'model', 'required', 'timestamps'],
      title: 'Mongoose Schemas & Models',
      explanation:
          'MongoDB stores flexible BSON/JSON documents in collections. Mongoose schemas define field types, validation rules (required, default), and automatic timestamps.',
      example:
          'const taskSchema = new Schema({\n  title: { type: String, required: true },\n  done: { type: Boolean, default: false },\n}, { timestamps: true });',
      exercise: 'Define a Mongoose schema with required fields and timestamps.',
      recallCheck: LessonRecallCheck(
        question: 'What does { timestamps: true } add to a Mongoose schema?',
        options: [
          'createdAt and updatedAt fields automatically',
          'A primary SQL key',
          'Automatic password hashing',
          'A WebSocket connection',
        ],
        correctIndex: 0,
      ),
    ),
    Lesson(
      id: 'mongo-crud-queries',
      trackId: 'mongodb',
      trackTitle: 'MongoDB',
      category: 'mern',
      chapterNumber: 2,
      chapterTitle: 'CRUD Queries & Sorting',
      challengeId: 'mongo-query',
      practiceKind: ChallengeKind.backend,
      backendLanguage: 'mongodb',
      practiceKeywords: ['find', 'findOne', 'create', 'sort'],
      title: 'CRUD Queries, Filtering & Sorting',
      explanation:
          'Use Model.find(filter), Model.findOne(), Model.create(), and Model.findOneAndUpdate() to perform CRUD operations scoped to the authenticated userId.',
      example:
          'const cards = await MemoryCard.find({ userId })\n  .sort({ updatedAt: -1 })\n  .limit(20);',
      exercise: 'Query documents matching a topic or userId and print the matched result.',
      recallCheck: LessonRecallCheck(
        question: 'Why should user-owned queries always include userId in the filter?',
        options: [
          'To prevent users from reading or modifying another user\'s data',
          'Because MongoDB rejects queries without userId',
          'To disable indexes',
          'To convert BSON to XML',
        ],
        correctIndex: 0,
      ),
    ),
    Lesson(
      id: 'mongo-indexes',
      trackId: 'mongodb',
      trackTitle: 'MongoDB',
      category: 'mern',
      chapterNumber: 3,
      chapterTitle: 'Indexes & Aggregation',
      challengeId: 'mongo-query',
      practiceKind: ChallengeKind.backend,
      backendLanguage: 'mongodb',
      practiceKeywords: ['index', 'unique', 'sort', 'updatedAt'],
      title: 'Schemas, Queries & Indexes',
      explanation:
          'MongoDB compound indexes like { userId: 1, clientId: 1 } speed up per-user queries and enforce uniqueness.',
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

  static List<CourseTrack> get courses {
    final grouped = <String, List<Lesson>>{};
    for (final lesson in all) {
      grouped.putIfAbsent(lesson.trackId, () => []).add(lesson);
    }
    return grouped.entries.map((entry) {
      final chapters = [...entry.value]
        ..sort((a, b) => a.chapterNumber.compareTo(b.chapterNumber));
      final first = chapters.first;
      return CourseTrack(
        id: entry.key,
        title: first.trackTitle,
        category: first.category,
        subtitle: '${chapters.length} chapters',
        chapters: chapters,
      );
    }).toList();
  }
}
