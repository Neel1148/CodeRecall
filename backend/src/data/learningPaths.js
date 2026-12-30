export const LEARNING_PATHS = [
  {
    id: 'html-css',
    title: 'HTML & CSS',
    track: 'mern',
    lessons: [
      {
        id: 'html-semantic-nav',
        chapterNumber: 1,
        chapterTitle: 'Semantic HTML & Flexbox',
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
      {
        id: 'html-css-box-model',
        chapterNumber: 2,
        chapterTitle: 'Box Model & Selectors',
        title: 'CSS Box Model & Form Inputs',
        explanation:
          'Every HTML element is a box with content, padding, border, and margin. box-sizing: border-box keeps padding and border inside the declared width.',
        example: '* { box-sizing: border-box; }\n.card { width: 320px; padding: 16px; border: 2px solid #27324a; }',
        exercise: 'Build a centered form card using border-box, padding, and clear input borders.',
        recallCheck: {
          question: 'What does box-sizing: border-box include in an element\'s width?',
          options: ['Only text content', 'Content, padding, and border', 'Margin only', 'Padding only'],
          correctIndex: 1,
        },
      },
      {
        id: 'html-css-grid',
        chapterNumber: 3,
        chapterTitle: 'CSS Grid Layouts',
        title: 'Responsive CSS Grid Cards',
        explanation:
          'CSS Grid builds 2D layouts with display: grid and grid-template-columns.',
        example: '.grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 16px; }',
        exercise: 'Arrange 3 feature cards in a 3-column CSS Grid with 16px gap.',
        recallCheck: {
          question: 'Which CSS property defines the column tracks in a Grid container?',
          options: ['flex-direction', 'grid-template-columns', 'column-wrap', 'align-content'],
          correctIndex: 1,
        },
      },
      {
        id: 'html-css-responsive',
        chapterNumber: 4,
        chapterTitle: 'Media Queries & Transitions',
        title: 'Media Queries & Smooth Transitions',
        explanation:
          'Media queries adapt layouts to mobile viewports while CSS transitions animate hover and state changes.',
        example: '@media (max-width: 640px) { .grid { grid-template-columns: 1fr; } }',
        exercise: 'Stack a multi-column layout into 1 column below 640px.',
        recallCheck: {
          question: 'Which CSS at-rule applies styles only when the viewport is 640px or narrower?',
          options: ['@viewport (max: 640px)', '@media (max-width: 640px)', '@screen <= 640px', '@responsive (640px)'],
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
        id: 'js-variables-functions',
        chapterNumber: 1,
        chapterTitle: 'Variables & Functions',
        title: 'Scope, const/let & Arrow Functions',
        explanation:
          'Prefer const for bindings that are not reassigned and let when reassignment is needed.',
        example: 'const greet = (name = "Developer") => `Hello, ${name}!`;',
        exercise: 'Write a validateEmail(email) arrow function that checks for "@" and ".".',
        recallCheck: {
          question: 'When should you use const instead of let in JavaScript?',
          options: ['Only for numbers', 'Whenever the variable binding will not be reassigned', 'Only inside classes', 'For global scope'],
          correctIndex: 1,
        },
      },
      {
        id: 'js-arrays-objects',
        chapterNumber: 2,
        chapterTitle: 'Arrays, Objects & ES6+',
        title: 'Array Methods & Destructuring',
        explanation:
          'Use .map(), .filter(), and .reduce() to transform data without mutating the original array.',
        example: 'const active = tasks.filter(t => !t.done);\nconst titles = active.map(({ title }) => title);',
        exercise: 'Filter completed tasks from an array and map them to their titles.',
        recallCheck: {
          question: 'Which Array method returns a new array containing only items that pass a test?',
          options: ['.forEach()', '.filter()', '.find()', '.push()'],
          correctIndex: 1,
        },
      },
      {
        id: 'js-dom-events',
        chapterNumber: 3,
        chapterTitle: 'DOM & Event Listeners',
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
      {
        id: 'js-async-fetch',
        chapterNumber: 4,
        chapterTitle: 'Async JS & Fetch API',
        title: 'Promises, async/await & Fetch',
        explanation:
          'Async functions pause at await until a Promise settles. Check response.ok before calling response.json().',
        example: 'const res = await fetch("/api/users");\nif (!res.ok) throw new Error("Failed");\nconst data = await res.json();',
        exercise: 'Fetch JSON from an endpoint with async/await and handle non-OK responses.',
        recallCheck: {
          question: 'What does an async function always return?',
          options: ['undefined', 'A Promise', 'A JSON string', 'An Event'],
          correctIndex: 1,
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
        chapterNumber: 1,
        chapterTitle: 'Null Safety & Types',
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
      {
        id: 'dart-collections-functions',
        chapterNumber: 2,
        chapterTitle: 'Collections & Functions',
        title: 'Lists, Maps & Named Parameters',
        explanation: 'Named parameters with required make Flutter widget constructors clear and type-safe.',
        example: 'void logTask({required String title, bool done = false}) => print("$title: $done");',
        exercise: 'Create a function with required named parameters and filter a List<String>.',
        recallCheck: {
          question: 'How do you mark a named parameter as mandatory in Dart?',
          options: ['mandatory', 'required', '@NotNull', 'const'],
          correctIndex: 1,
        },
      },
      {
        id: 'dart-oop-classes',
        chapterNumber: 3,
        chapterTitle: 'Classes, Constructors & Mixins',
        title: 'Classes, Const Constructors & Mixins',
        explanation: 'Dart classes use const constructors for immutable models and mixins (`with`) to share behavior.',
        example: 'class LessonItem { const LessonItem({required this.id}); final String id; }',
        exercise: 'Define an immutable class with a const constructor and final fields.',
        recallCheck: {
          question: 'Why are const constructors common in Dart & Flutter?',
          options: [
            'They allow compile-time canonicalized immutable instances',
            'They make all fields mutable',
            'They convert objects to JSON',
            'They bypass type checking',
          ],
          correctIndex: 0,
        },
      },
      {
        id: 'dart-streams-futures',
        chapterNumber: 4,
        chapterTitle: 'Futures & Streams',
        title: 'Futures, Streams & Error Handling',
        explanation: 'Future<T> emits a single async value; Stream<T> emits a sequence over time via async*/yield.',
        example: 'Stream<int> countStream(int max) async* { for (var i = 1; i <= max; i++) yield i; }',
        exercise: 'Write an async* generator that yields numbers 1 to 3.',
        recallCheck: {
          question: 'Which keyword emits a value from an async* Stream generator?',
          options: ['return', 'emit', 'yield', 'await'],
          correctIndex: 2,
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
        id: 'flutter-widgets-basics',
        chapterNumber: 1,
        chapterTitle: 'Widgets & Widget Tree',
        title: 'Widgets: Stateless vs Stateful',
        explanation:
          'In Flutter, everything is a widget. StatelessWidget renders immutable UI, while StatefulWidget holds mutable State and calls setState() to rebuild.',
        example:
          'class GreetingCard extends StatelessWidget {\n  const GreetingCard({super.key, required this.name});\n  final String name;\n  Widget build(BuildContext context) => Card(child: Text("Hi, $name"));\n}',
        exercise: 'Build a StatelessWidget or StatefulWidget with Scaffold, AppBar, and a Card.',
        recallCheck: {
          question: 'Which method must you call inside a StatefulWidget to schedule a UI rebuild?',
          options: ['rebuild()', 'setState(() { ... })', 'updateWidget()', 'refresh()'],
          correctIndex: 1,
        },
      },
      {
        id: 'flutter-layout-widgets',
        chapterNumber: 2,
        chapterTitle: 'Layout Widgets',
        title: 'Column, Row, Expanded & Stack',
        explanation: 'Use Column, Row, Expanded, SizedBox, and Padding to arrange widgets cleanly without overflow.',
        example: 'Row(children: [const Icon(Icons.code), const SizedBox(width: 8), Expanded(child: Text("Layout"))])',
        exercise: 'Create a Column containing a Row with an Icon and an Expanded Text widget.',
        recallCheck: {
          question: 'Which widget makes a child fill remaining available space inside a Row or Column?',
          options: ['Container', 'Expanded', 'Center', 'Align'],
          correctIndex: 1,
        },
      },
      {
        id: 'flutter-lists-cards',
        chapterNumber: 3,
        chapterTitle: 'Lists, Cards & Material UI',
        title: 'ListView.builder, Cards & Buttons',
        explanation: 'ListView.builder lazily builds only visible items on screen, paired with Card and ListTile.',
        example: 'ListView.builder(itemCount: items.length, itemBuilder: (c, i) => Card(child: ListTile(title: Text(items[i]))))',
        exercise: 'Render a scrollable list of Card items using ListView.builder.',
        recallCheck: {
          question: 'Why is ListView.builder preferred over ListView(children: [...]) for large lists?',
          options: [
            'It creates items lazily only when scrolled into view',
            'It fetches data from an API',
            'It disables scrolling',
            'It only works with StatefulWidget',
          ],
          correctIndex: 0,
        },
      },
      {
        id: 'flutter-riverpod-state',
        chapterNumber: 4,
        chapterTitle: 'Riverpod State Management',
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
      {
        id: 'flutter-navigation-forms',
        chapterNumber: 5,
        chapterTitle: 'Navigation & Forms',
        title: 'Forms, TextFields & Navigation',
        explanation: 'Manage text input with TextEditingController and validate forms with TextFormField.',
        example: 'TextFormField(controller: _controller, validator: (v) => v!.isEmpty ? "Required" : null)',
        exercise: 'Build a Form with a TextFormField validator and a submit ElevatedButton.',
        recallCheck: {
          question: 'Which controller reads and updates text inside a TextField?',
          options: ['ScrollController', 'TextEditingController', 'AnimationController', 'PageController'],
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
        id: 'react-components-props',
        chapterNumber: 1,
        chapterTitle: 'Components, JSX & Props',
        title: 'Functional Components & Props',
        explanation: 'React components are functions that accept props and return JSX.',
        example: 'function CourseCard({ title }) { return <div className="card"><h3>{title}</h3></div>; }',
        exercise: 'Create a reusable Card component accepting title and description props.',
        recallCheck: {
          question: 'In React, how is data passed from a parent component to a child component?',
          options: ['Via props', 'Via global variables', 'Via SQL', 'Via CSS classes'],
          correctIndex: 0,
        },
      },
      {
        id: 'react-hooks-state',
        chapterNumber: 2,
        chapterTitle: 'State & useState Hook',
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
      {
        id: 'react-useeffect-fetch',
        chapterNumber: 3,
        chapterTitle: 'useEffect & Data Fetching',
        title: 'Side Effects with useEffect',
        explanation: 'useEffect runs side effects after render; pass [] to run once on mount.',
        example: 'useEffect(() => { fetch("/api/courses").then(r => r.json()).then(setCourses); }, []);',
        exercise: 'Fetch a list of courses inside useEffect on component mount.',
        recallCheck: {
          question: 'What does passing an empty dependency array [] to useEffect do?',
          options: ['Runs on every keystroke', 'Runs once after the initial mount', 'Disables component', 'Throws an error'],
          correctIndex: 1,
        },
      },
      {
        id: 'react-lists-keys',
        chapterNumber: 4,
        chapterTitle: 'Lists, Keys & Conditional UI',
        title: 'Rendering Lists with Stable Keys',
        explanation: 'Render arrays in JSX using .map() and give each item a unique key prop.',
        example: '<ul>{items.map(item => <li key={item.id}>{item.name}</li>)}</ul>',
        exercise: 'Render a list of todo items with unique keys and an empty-state message.',
        recallCheck: {
          question: 'Why should each item in a React .map() list have a unique key prop?',
          options: [
            'So React can identify which items changed, added, or were removed',
            'To style the element in CSS',
            'To sort the array',
            'To store in localStorage',
          ],
          correctIndex: 0,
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
        chapterNumber: 1,
        chapterTitle: 'Modules & Async File I/O',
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
      {
        id: 'node-event-loop',
        chapterNumber: 2,
        chapterTitle: 'Event Loop & Promises',
        title: 'Event Loop & Concurrent Promises',
        explanation: 'Use Promise.all() to run independent async operations concurrently.',
        example: 'const [users, posts] = await Promise.all([fetchUsers(), fetchPosts()]);',
        exercise: 'Run two async tasks in parallel with Promise.all and log the combined result.',
        recallCheck: {
          question: 'What does Promise.all([p1, p2]) do?',
          options: ['Runs sequentially', 'Resolves when all promises resolve, or rejects if any rejects', 'Returns fastest only', 'Cancels p2'],
          correctIndex: 1,
        },
      },
      {
        id: 'node-http-env',
        chapterNumber: 3,
        chapterTitle: 'HTTP & Environment Config',
        title: 'Environment Variables & JSON APIs',
        explanation: 'Store secrets and config in process.env instead of hardcoding them.',
        example: 'const port = Number(process.env.PORT || 4000);',
        exercise: 'Read config from process.env with a safe default and print a JSON status object.',
        recallCheck: {
          question: 'Where should API keys and database URIs be stored in a Node.js app?',
          options: ['Hardcoded in frontend', 'In environment variables (process.env)', 'Inside CSS', 'In package.json'],
          correctIndex: 1,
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
        id: 'express-routing-json',
        chapterNumber: 1,
        chapterTitle: 'REST Routes & Params',
        title: 'REST Routes, Params & JSON',
        explanation: 'Express maps HTTP verbs to route handlers and reads dynamic URL params via req.params.',
        example: 'app.get("/api/items/:id", (req, res) => res.status(200).json({ id: req.params.id }));',
        exercise: 'Create a GET route returning status 200 and a JSON payload with items.',
        recallCheck: {
          question: 'Where are dynamic URL route parameters like :id stored in Express?',
          options: ['req.headers', 'req.params', 'res.locals', 'req.cookies'],
          correctIndex: 1,
        },
      },
      {
        id: 'express-middleware',
        chapterNumber: 2,
        chapterTitle: 'Auth & Middleware',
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
      {
        id: 'express-error-validation',
        chapterNumber: 3,
        chapterTitle: 'Validation & Error Handling',
        title: 'Payload Validation & Error Middleware',
        explanation: 'Validate req.body early and centralize errors in a 4-argument (err, req, res, next) middleware.',
        example: 'app.use((err, _req, res, _next) => res.status(500).json({ error: err.message }));',
        exercise: 'Validate req.body.title in a POST route and return 400 if empty.',
        recallCheck: {
          question: 'How many parameters does an Express error-handling middleware function take?',
          options: ['2 (req, res)', '3 (req, res, next)', '4 (err, req, res, next)', '1 (err)'],
          correctIndex: 2,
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
        id: 'mongo-schemas-models',
        chapterNumber: 1,
        chapterTitle: 'Documents & Schemas',
        title: 'Mongoose Schemas & Models',
        explanation: 'Mongoose schemas define field types, validation rules, and automatic timestamps.',
        example: 'const taskSchema = new Schema({ title: { type: String, required: true } }, { timestamps: true });',
        exercise: 'Define a Mongoose schema with required fields and timestamps.',
        recallCheck: {
          question: 'What does { timestamps: true } add to a Mongoose schema?',
          options: ['createdAt and updatedAt fields', 'A primary SQL key', 'Password hashing', 'WebSockets'],
          correctIndex: 0,
        },
      },
      {
        id: 'mongo-crud-queries',
        chapterNumber: 2,
        chapterTitle: 'CRUD Queries & Sorting',
        title: 'CRUD Queries, Filtering & Sorting',
        explanation: 'Scope queries to userId using Model.find({ userId }).sort({ updatedAt: -1 }).',
        example: 'const cards = await MemoryCard.find({ userId }).sort({ updatedAt: -1 }).limit(20);',
        exercise: 'Query documents matching a topic or userId and print the matched result.',
        recallCheck: {
          question: 'Why should user-owned queries always include userId in the filter?',
          options: [
            'To prevent users from reading or modifying another user\'s data',
            'Because MongoDB rejects queries without userId',
            'To disable indexes',
            'To convert BSON to XML',
          ],
          correctIndex: 0,
        },
      },
      {
        id: 'mongo-indexes',
        chapterNumber: 3,
        chapterTitle: 'Indexes & Aggregation',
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
