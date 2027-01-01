"""Complete hierarchical JavaScript curriculum (20 topics)."""

from __future__ import annotations

from .builder import build_language_from_specs


def build_javascript_language():
    return build_language_from_specs(
        language_id="javascript",
        name="JavaScript",
        description="Dynamic language of the web, powering interactive browser UIs and Node.js servers.",
        subject_specs=[
            {
                "id": "core_js",
                "title": "JavaScript Fundamentals",
                "topics": [
                    {
                        "id": "fundamentals",
                        "title": "Fundamentals",
                        "difficulty": "beginner",
                        "subtopics": [
                            {
                                "id": "execution_console",
                                "title": "Statements & Console Output",
                                "concepts": [
                                    {
                                        "slug": "console_log",
                                        "title": "Running JS & console.log",
                                        "difficulty": "beginner",
                                        "explanation": "JavaScript executes top-to-bottom in browsers or Node.js. console.log() prints values for inspection.",
                                        "code": 'console.log("Hello, JavaScript!");',
                                        "expected_output": "Hello, JavaScript!",
                                        "line_by_line": ['console.log("Hello, JavaScript!"); — Outputs string to console.'],
                                        "exercise_prompt": "Log 'CodeRecall JS' to the console.",
                                        "starter_code": "// Log message",
                                        "solution": 'console.log("CodeRecall JS");',
                                        "exercise_output": "CodeRecall JS",
                                        "real_world_application": "Debugging browser events and API responses.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "variables",
                        "title": "Variables",
                        "difficulty": "beginner",
                        "prerequisites": ["fundamentals"],
                        "subtopics": [
                            {
                                "id": "let_const",
                                "title": "let, const & Block Scope",
                                "concepts": [
                                    {
                                        "slug": "let_const_scope",
                                        "title": "Prefer const, use let when reassigning",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["javascript.fundamentals.console_log"],
                                        "explanation": "const prevents reassignment, while let allows it. Both are block-scoped, avoiding var hoisting bugs.",
                                        "code": "const appName = 'CodeRecall';\nlet count = 1;\ncount += 1;\nconsole.log(appName, count);",
                                        "expected_output": "CodeRecall 2",
                                        "line_by_line": [
                                            "const appName = 'CodeRecall'; — Immutable binding.",
                                            "let count = 1; count += 1; — Mutable block-scoped variable.",
                                            "console.log(appName, count); — Prints both values.",
                                        ],
                                        "exercise_prompt": "Declare const PI = 3.14 and let r = 2, then log PI * r * r.",
                                        "starter_code": "// Declare PI and r",
                                        "solution": "const PI = 3.14;\nlet r = 2;\nconsole.log(PI * r * r);",
                                        "exercise_output": "12.56",
                                        "real_world_application": "Managing component state and configuration constants.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "data_types",
                        "title": "Data Types",
                        "difficulty": "beginner",
                        "prerequisites": ["variables"],
                        "subtopics": [
                            {
                                "id": "primitives_typeof",
                                "title": "Primitives & typeof",
                                "concepts": [
                                    {
                                        "slug": "js_types",
                                        "title": "string, number, boolean, null, undefined",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["javascript.variables.let_const_scope"],
                                        "explanation": "JavaScript values are dynamically typed. undefined means not assigned yet; null means intentionally empty.",
                                        "code": 'console.log(typeof 42, typeof "hi", typeof true, typeof undefined);',
                                        "expected_output": "number string boolean undefined",
                                        "line_by_line": ["typeof <val> — Returns the runtime type string."],
                                        "exercise_prompt": "Log typeof null and typeof 'js'.",
                                        "starter_code": "// Check types",
                                        "solution": "console.log(typeof null, typeof 'js');",
                                        "exercise_output": "object string",
                                        "real_world_application": "Validating JSON payloads at runtime.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "operators",
                        "title": "Operators",
                        "difficulty": "beginner",
                        "prerequisites": ["data_types"],
                        "subtopics": [
                            {
                                "id": "strict_equality",
                                "title": "=== vs == & Logical Operators",
                                "concepts": [
                                    {
                                        "slug": "strict_eq",
                                        "title": "Strict Equality (===) & Nullish Coalescing (??)",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["javascript.data_types.js_types"],
                                        "explanation": "=== checks both value and type without coercion. ?? provides a fallback only when the left side is null or undefined.",
                                        "code": 'console.log(5 === "5");\nconst name = null ?? "Guest";\nconsole.log(name);',
                                        "expected_output": "false\nGuest",
                                        "line_by_line": [
                                            '5 === "5" — False because number !== string.',
                                            'null ?? "Guest" — Falls back to "Guest".',
                                        ],
                                        "exercise_prompt": "Use ?? to default undefined port to 4000 and log it.",
                                        "starter_code": "const port = undefined;\n// Default to 4000",
                                        "solution": "const port = undefined;\nconsole.log(port ?? 4000);",
                                        "exercise_output": "4000",
                                        "real_world_application": "Reading optional environment variables and API fields.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "conditions",
                        "title": "Conditions",
                        "difficulty": "beginner",
                        "prerequisites": ["operators"],
                        "subtopics": [
                            {
                                "id": "if_ternary",
                                "title": "if/else & Ternary Operator",
                                "concepts": [
                                    {
                                        "slug": "branching",
                                        "title": "if/else and Ternary Expressions",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["javascript.operators.strict_eq"],
                                        "explanation": "Use if/else for multi-line branching and ? : for concise inline conditional values.",
                                        "code": "const age = 20;\nconst label = age >= 18 ? 'Adult' : 'Minor';\nconsole.log(label);",
                                        "expected_output": "Adult",
                                        "line_by_line": ["age >= 18 ? 'Adult' : 'Minor' — Evaluates to 'Adult'."],
                                        "exercise_prompt": "Use a ternary operator to set status to 'Pass' if score >= 50 else 'Fail' for score = 45.",
                                        "starter_code": "const score = 45;\n// Set status",
                                        "solution": "const score = 45;\nconst status = score >= 50 ? 'Pass' : 'Fail';\nconsole.log(status);",
                                        "exercise_output": "Fail",
                                        "real_world_application": "Conditional JSX rendering in React.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "loops",
                        "title": "Loops",
                        "difficulty": "beginner",
                        "prerequisites": ["conditions"],
                        "subtopics": [
                            {
                                "id": "for_of",
                                "title": "for, while & for...of",
                                "concepts": [
                                    {
                                        "slug": "iteration",
                                        "title": "Looping with for and for...of",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["javascript.conditions.branching"],
                                        "explanation": "for...of iterates cleanly over iterable values like arrays and strings.",
                                        "code": "for (const ch of 'JS') {\n  console.log(ch);\n}",
                                        "expected_output": "J\nS",
                                        "line_by_line": ["for (const ch of 'JS') — Iterates each character."],
                                        "exercise_prompt": "Loop from 1 to 3 with a for loop and log each number.",
                                        "starter_code": "// Write for loop",
                                        "solution": "for (let i = 1; i <= 3; i++) console.log(i);",
                                        "exercise_output": "1\n2\n3",
                                        "real_world_application": "Iterating over DOM nodes or API records.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "functions",
                        "title": "Functions",
                        "difficulty": "beginner",
                        "prerequisites": ["variables", "conditions"],
                        "subtopics": [
                            {
                                "id": "arrow_functions",
                                "title": "Function Declarations & Arrow Functions",
                                "concepts": [
                                    {
                                        "slug": "functions_arrows",
                                        "title": "Functions & Arrow Syntax",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["javascript.variables.let_const_scope", "javascript.conditions.branching"],
                                        "explanation": "Functions are first-class values in JS. Arrow functions provide concise syntax and lexical `this`.",
                                        "code": "const double = (n) => n * 2;\nconsole.log(double(6));",
                                        "expected_output": "12",
                                        "line_by_line": ["const double = (n) => n * 2; — Arrow function with implicit return."],
                                        "exercise_prompt": "Write an arrow function add(a, b) and log add(4, 5).",
                                        "starter_code": "// Write add",
                                        "solution": "const add = (a, b) => a + b;\nconsole.log(add(4, 5));",
                                        "exercise_output": "9",
                                        "real_world_application": "Callbacks, event handlers, and array transformations.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "arrays",
                        "title": "Arrays",
                        "difficulty": "beginner",
                        "prerequisites": ["loops", "functions"],
                        "subtopics": [
                            {
                                "id": "array_methods",
                                "title": "map, filter, reduce",
                                "concepts": [
                                    {
                                        "slug": "map_filter",
                                        "title": "Immutable Array Transformations",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["javascript.loops.iteration", "javascript.functions.functions_arrows"],
                                        "explanation": "map transforms every item into a new array; filter keeps items matching a predicate.",
                                        "code": "const nums = [1, 2, 3, 4];\nconst evensDoubled = nums.filter(n => n % 2 === 0).map(n => n * 2);\nconsole.log(evensDoubled);",
                                        "expected_output": "[ 4, 8 ]",
                                        "line_by_line": [
                                            "nums.filter(n => n % 2 === 0) — Keeps [2, 4].",
                                            ".map(n => n * 2) — Doubles to [4, 8].",
                                        ],
                                        "exercise_prompt": "Use map to convert [1, 2, 3] into [10, 20, 30].",
                                        "starter_code": "const arr = [1, 2, 3];",
                                        "solution": "console.log([1, 2, 3].map(n => n * 10));",
                                        "exercise_output": "[ 10, 20, 30 ]",
                                        "real_world_application": "Rendering lists in React from API arrays.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "objects",
                        "title": "Objects",
                        "difficulty": "beginner",
                        "prerequisites": ["variables"],
                        "subtopics": [
                            {
                                "id": "object_literals",
                                "title": "Properties & Methods",
                                "concepts": [
                                    {
                                        "slug": "object_basics",
                                        "title": "Object Literals & Property Access",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["javascript.variables.let_const_scope"],
                                        "explanation": "Objects store key-value pairs. Access properties with dot notation (user.name) or bracket notation.",
                                        "code": "const user = { name: 'Sam', role: 'learner' };\nconsole.log(user.name);",
                                        "expected_output": "Sam",
                                        "line_by_line": ["const user = { ... } — Creates an object literal."],
                                        "exercise_prompt": "Create a book object with title and pages, then log book.title.",
                                        "starter_code": "// Create book object",
                                        "solution": "const book = { title: 'JS Guide', pages: 120 };\nconsole.log(book.title);",
                                        "exercise_output": "JS Guide",
                                        "real_world_application": "JSON payloads, configuration objects, and state.",
                                    }
                                ],
                            }
                        ],
                    },
                ],
            },
            {
                "id": "browser_async",
                "title": "DOM, ES6+ & Asynchronous JS",
                "topics": [
                    {
                        "id": "dom",
                        "title": "DOM",
                        "difficulty": "intermediate",
                        "prerequisites": ["functions", "objects"],
                        "subtopics": [
                            {
                                "id": "dom_selection",
                                "title": "Selecting & Updating Elements",
                                "concepts": [
                                    {
                                        "slug": "query_selector",
                                        "title": "querySelector & textContent",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["javascript.functions.functions_arrows", "javascript.objects.object_basics"],
                                        "explanation": "The DOM represents HTML as a tree. document.querySelector() finds elements and textContent updates text safely without XSS.",
                                        "code": "const title = document.querySelector('#title');\ntitle.textContent = 'Updated!';",
                                        "expected_output": "(Updates #title text in browser DOM)",
                                        "line_by_line": ["document.querySelector('#title') — Finds first matching element."],
                                        "exercise_prompt": "Select an element with class .status and set its textContent to 'Ready'.",
                                        "starter_code": "// Select .status",
                                        "solution": "document.querySelector('.status').textContent = 'Ready';",
                                        "exercise_output": "(DOM updated)",
                                        "real_world_application": "Dynamic UI updates without page reloads.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "events",
                        "title": "Events",
                        "difficulty": "intermediate",
                        "prerequisites": ["dom"],
                        "subtopics": [
                            {
                                "id": "event_listeners",
                                "title": "addEventListener",
                                "concepts": [
                                    {
                                        "slug": "click_events",
                                        "title": "Handling User Events",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["javascript.dom.query_selector"],
                                        "explanation": "addEventListener attaches a callback to DOM events like click, input, or submit.",
                                        "code": "btn.addEventListener('click', (e) => {\n  console.log('Clicked!', e.type);\n});",
                                        "expected_output": "Clicked! click",
                                        "line_by_line": ["btn.addEventListener('click', ...) — Registers click handler."],
                                        "exercise_prompt": "Attach a submit listener to form that calls e.preventDefault().",
                                        "starter_code": "// Add submit listener",
                                        "solution": "form.addEventListener('submit', (e) => e.preventDefault());",
                                        "exercise_output": "(Prevents page reload)",
                                        "real_world_application": "Interactive forms, modals, and keyboard shortcuts.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "es6_plus",
                        "title": "ES6+",
                        "difficulty": "intermediate",
                        "prerequisites": ["arrays", "objects"],
                        "subtopics": [
                            {
                                "id": "destructuring_spread",
                                "title": "Destructuring, Spread & Template Literals",
                                "concepts": [
                                    {
                                        "slug": "destructuring",
                                        "title": "Destructuring & Spread Operator (...)",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["javascript.arrays.map_filter", "javascript.objects.object_basics"],
                                        "explanation": "Destructuring unpacks properties/elements into variables; spread (...) copies or merges arrays/objects immutably.",
                                        "code": "const user = { name: 'Leo', age: 25 };\nconst { name } = user;\nconst updated = { ...user, age: 26 };\nconsole.log(`${name} is ${updated.age}`);",
                                        "expected_output": "Leo is 26",
                                        "line_by_line": [
                                            "const { name } = user; — Extracts name.",
                                            "const updated = { ...user, age: 26 }; — Clones with override.",
                                        ],
                                        "exercise_prompt": "Merge [1, 2] and [3, 4] using spread and log the result.",
                                        "starter_code": "// Merge arrays",
                                        "solution": "console.log([...[1, 2], ...[3, 4]]);",
                                        "exercise_output": "[ 1, 2, 3, 4 ]",
                                        "real_world_application": "Immutable state updates in React and Redux.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "promises",
                        "title": "Promises",
                        "difficulty": "intermediate",
                        "prerequisites": ["functions"],
                        "subtopics": [
                            {
                                "id": "promise_chain",
                                "title": "Creating & Chaining Promises",
                                "concepts": [
                                    {
                                        "slug": "promise_basics",
                                        "title": "Pending, Fulfilled & Rejected Promises",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["javascript.functions.functions_arrows"],
                                        "explanation": "A Promise represents an eventual async result. Handle success with .then() and errors with .catch().",
                                        "code": "Promise.resolve(42)\n  .then(v => v * 2)\n  .then(v => console.log(v));",
                                        "expected_output": "84",
                                        "line_by_line": ["Promise.resolve(42) — Creates a fulfilled promise."],
                                        "exercise_prompt": "Create a Promise that resolves to 'Done' and log it in .then().",
                                        "starter_code": "// Create Promise",
                                        "solution": "Promise.resolve('Done').then(msg => console.log(msg));",
                                        "exercise_output": "Done",
                                        "real_world_application": "Database queries, timers, and network requests.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "async_await",
                        "title": "Async/Await",
                        "difficulty": "intermediate",
                        "prerequisites": ["promises"],
                        "subtopics": [
                            {
                                "id": "async_try_catch",
                                "title": "async Functions & try/catch",
                                "concepts": [
                                    {
                                        "slug": "async_await_flow",
                                        "title": "Sequential & Parallel Async/Await",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["javascript.promises.promise_basics"],
                                        "explanation": "async/await lets you write asynchronous Promise code that reads like synchronous code, with try/catch for errors.",
                                        "code": "async function run() {\n  const val = await Promise.resolve('Ready');\n  console.log(val);\n}\nrun();",
                                        "expected_output": "Ready",
                                        "line_by_line": ["await Promise.resolve('Ready') — Pauses until resolved."],
                                        "exercise_prompt": "Write an async function getNum() returning 10 and await it.",
                                        "starter_code": "// Write async getNum",
                                        "solution": "async function getNum() { return 10; }\ngetNum().then(console.log);",
                                        "exercise_output": "10",
                                        "real_world_application": "Clean backend controllers and React data fetching.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "fetch_api",
                        "title": "Fetch API",
                        "difficulty": "intermediate",
                        "prerequisites": ["async_await", "es6_plus"],
                        "subtopics": [
                            {
                                "id": "http_fetch",
                                "title": "GET & POST Requests",
                                "concepts": [
                                    {
                                        "slug": "fetch_json",
                                        "title": "Fetching JSON & Checking response.ok",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["javascript.async_await.async_await_flow"],
                                        "explanation": "fetch() only rejects on network failure, not HTTP 404/500—always check response.ok before calling response.json().",
                                        "code": "async function loadUser() {\n  const res = await fetch('/api/user');\n  if (!res.ok) throw new Error('HTTP ' + res.status);\n  return res.json();\n}",
                                        "expected_output": "(Returns parsed JSON user object)",
                                        "line_by_line": ["if (!res.ok) — Guards against 4xx/5xx responses."],
                                        "exercise_prompt": "Write a fetch('/health') call and check if res.ok.",
                                        "starter_code": "// Fetch /health",
                                        "solution": "const res = await fetch('/health');\nif (!res.ok) throw new Error('Failed');",
                                        "exercise_output": "(Checks health endpoint)",
                                        "real_world_application": "Communicating with REST APIs from browsers and Node.js.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "modules",
                        "title": "Modules",
                        "difficulty": "intermediate",
                        "prerequisites": ["functions", "es6_plus"],
                        "subtopics": [
                            {
                                "id": "esm_import_export",
                                "title": "ES Modules (import/export)",
                                "concepts": [
                                    {
                                        "slug": "esm_exports",
                                        "title": "Named and Default Exports",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["javascript.es6_plus.destructuring"],
                                        "explanation": "ES Modules organize code into isolated files using export and import.",
                                        "code": "// math.js\nexport const add = (a, b) => a + b;\n// app.js\nimport { add } from './math.js';",
                                        "expected_output": "(Imports add cleanly)",
                                        "line_by_line": ["export const add — Exposes named binding."],
                                        "exercise_prompt": "Export a function greet(name) as a named export.",
                                        "starter_code": "// Export greet",
                                        "solution": "export const greet = (name) => `Hi ${name}`;",
                                        "exercise_output": "(Module exports greet)",
                                        "real_world_application": "Modular Node.js backends and Vite/React apps.",
                                    }
                                ],
                            }
                        ],
                    },
                ],
            },
            {
                "id": "deep_js",
                "title": "Closures, Prototypes & OOP",
                "topics": [
                    {
                        "id": "closures",
                        "title": "Closures",
                        "difficulty": "advanced",
                        "prerequisites": ["functions"],
                        "subtopics": [
                            {
                                "id": "lexical_scope",
                                "title": "Lexical Scope & Private State",
                                "concepts": [
                                    {
                                        "slug": "closure_counter",
                                        "title": "Functions Remembering Outer Scope",
                                        "difficulty": "advanced",
                                        "prerequisite_ids": ["javascript.functions.functions_arrows"],
                                        "explanation": "A closure is a function bundled with its lexical environment, allowing it to remember outer variables even after the outer function returns.",
                                        "code": "function makeCounter() {\n  let count = 0;\n  return () => ++count;\n}\nconst next = makeCounter();\nconsole.log(next(), next());",
                                        "expected_output": "1 2",
                                        "line_by_line": ["return () => ++count; — Inner arrow function closes over count."],
                                        "exercise_prompt": "Write makeAdder(x) returning a function (y) => x + y.",
                                        "starter_code": "function makeAdder(x) {\n  // Return closure\n}",
                                        "solution": "function makeAdder(x) { return (y) => x + y; }\nconsole.log(makeAdder(5)(3));",
                                        "exercise_output": "8",
                                        "real_world_application": "React hooks, memoization, and debouncing.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "prototypes",
                        "title": "Prototypes",
                        "difficulty": "advanced",
                        "prerequisites": ["objects", "functions"],
                        "subtopics": [
                            {
                                "id": "prototype_chain",
                                "title": "Prototype Chain & Inheritance",
                                "concepts": [
                                    {
                                        "slug": "proto_lookup",
                                        "title": "Prototype Lookup Mechanism",
                                        "difficulty": "advanced",
                                        "prerequisite_ids": ["javascript.objects.object_basics"],
                                        "explanation": "Every JS object has an internal [[Prototype]] link. When a property isn't found on the object, JS walks up the prototype chain.",
                                        "code": "const base = { greet() { return 'Hi'; } };\nconst child = Object.create(base);\nconsole.log(child.greet());",
                                        "expected_output": "Hi",
                                        "line_by_line": ["Object.create(base) — Sets base as child's prototype."],
                                        "exercise_prompt": "Create proto = { kind: 'car' } and obj = Object.create(proto), then log obj.kind.",
                                        "starter_code": "// Use Object.create",
                                        "solution": "const proto = { kind: 'car' };\nconst obj = Object.create(proto);\nconsole.log(obj.kind);",
                                        "exercise_output": "car",
                                        "real_world_application": "Understanding how JS classes and built-in methods work.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "oop",
                        "title": "OOP",
                        "difficulty": "advanced",
                        "prerequisites": ["prototypes", "es6_plus"],
                        "subtopics": [
                            {
                                "id": "classes_extends",
                                "title": "ES6 Classes & Inheritance",
                                "concepts": [
                                    {
                                        "slug": "js_classes",
                                        "title": "class, constructor & extends",
                                        "difficulty": "advanced",
                                        "prerequisite_ids": ["javascript.prototypes.proto_lookup"],
                                        "explanation": "ES6 class syntax provides clean syntactic sugar over JavaScript's prototype-based inheritance.",
                                        "code": "class Animal {\n  constructor(name) { this.name = name; }\n  speak() { return `${this.name} speaks`; }\n}\nconsole.log(new Animal('Fox').speak());",
                                        "expected_output": "Fox speaks",
                                        "line_by_line": ["constructor(name) — Initializes instance property."],
                                        "exercise_prompt": "Create class Dog extending Animal with speak() returning `${this.name} barks`.",
                                        "starter_code": "// Extend Animal",
                                        "solution": "class Dog extends Animal {\n  speak() { return `${this.name} barks`; }\n}",
                                        "exercise_output": "Rex barks",
                                        "real_world_application": "Custom Error classes and service abstractions.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "advanced_js",
                        "title": "Advanced JavaScript",
                        "difficulty": "professional",
                        "prerequisites": ["closures", "async_await", "oop"],
                        "subtopics": [
                            {
                                "id": "event_loop",
                                "title": "Event Loop, Microtasks & Macrotasks",
                                "concepts": [
                                    {
                                        "slug": "event_loop_microtasks",
                                        "title": "Call Stack, Microtasks (Promises) & Macrotasks",
                                        "difficulty": "professional",
                                        "prerequisite_ids": ["javascript.closures.closure_counter", "javascript.async_await.async_await_flow"],
                                        "explanation": "Synchronous code runs first, then all microtasks (Promise.then) drain before the next macrotask (setTimeout).",
                                        "code": "console.log('1');\nsetTimeout(() => console.log('2'), 0);\nPromise.resolve().then(() => console.log('3'));\nconsole.log('4');",
                                        "expected_output": "1\n4\n3\n2",
                                        "line_by_line": [
                                            "1 and 4 run synchronously.",
                                            "3 runs next from the microtask queue.",
                                            "2 runs last from the macrotask queue.",
                                        ],
                                        "exercise_prompt": "Predict the output order of sync log 'A', setTimeout 'B', Promise.then 'C'.",
                                        "starter_code": "// Output order?",
                                        "solution": "// A, C, B",
                                        "exercise_output": "A\nC\nB",
                                        "real_world_application": "Avoiding UI jank and race conditions in complex async apps.",
                                    }
                                ],
                            }
                        ],
                    },
                ],
            },
        ],
    )
