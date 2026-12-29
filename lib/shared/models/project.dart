/// Represents a saved HTML/CSS/JS project stored locally on the device.
class Project {
  const Project({
    required this.id,
    required this.name,
    required this.updatedAt,
    required this.html,
    required this.css,
    required this.js,
    this.projectType = 'web', // 'web' | 'react'
  });

  final String id;
  final String name;
  final DateTime updatedAt;
  final String html;
  final String css;
  final String js;
  final String projectType;

  static const String defaultHtml = '''<main class="card">
  <h1>Hello, CodeRecall!</h1>
  <p>Edit HTML, CSS, and JS, then tap Run.</p>
  <button id="btn">Click me</button>
</main>''';

  static const String defaultCss = '''body {
  margin: 0;
  min-height: 100vh;
  display: grid;
  place-items: center;
  background: #0f172a;
  color: #f8fafc;
  font-family: system-ui, sans-serif;
}

.card {
  padding: 24px;
  border-radius: 14px;
  background: #1e293b;
  text-align: center;
}

button {
  margin-top: 12px;
  padding: 10px 16px;
  border: 0;
  border-radius: 8px;
  background: #8b5cf6;
  color: white;
  font-weight: 600;
}''';

  static const String defaultJs = '''const btn = document.getElementById('btn');
let count = 0;

btn.addEventListener('click', () => {
  count += 1;
  console.log('Button clicked:', count);
  btn.textContent = 'Clicked ' + count + 'x';
});''';

  factory Project.starter({required String id, String name = 'Untitled Project'}) {
    return Project(
      id: id,
      name: name,
      updatedAt: DateTime.now(),
      html: defaultHtml,
      css: defaultCss,
      js: defaultJs,
      projectType: 'web',
    );
  }

  factory Project.reactStarter({required String id, String name = 'React App'}) {
    return Project(
      id: id,
      name: name,
      updatedAt: DateTime.now(),
      html: '<div id="root"></div>',
      css: defaultCss,
      js: '''function App() {
  const [count, setCount] = useState(0);

  return (
    <main className="card">
      <h1>React + CodeRecall</h1>
      <p>Edit App.jsx and tap Run to update.</p>
      <button onClick={() => {
        const next = count + 1;
        setCount(next);
        console.log('React count:', next);
      }}>
        Count: {count}
      </button>
    </main>
  );
}''',
      projectType: 'react',
    );
  }

  Project copyWith({
    String? id,
    String? name,
    DateTime? updatedAt,
    String? html,
    String? css,
    String? js,
    String? projectType,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      updatedAt: updatedAt ?? this.updatedAt,
      html: html ?? this.html,
      css: css ?? this.css,
      js: js ?? this.js,
      projectType: projectType ?? this.projectType,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'updatedAt': updatedAt.toIso8601String(),
    'html': html,
    'css': css,
    'js': js,
    'projectType': projectType,
  };

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? 'Untitled Project',
      updatedAt:
          DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
      html: (json['html'] as String?) ?? '',
      css: (json['css'] as String?) ?? '',
      js: (json['js'] as String?) ?? '',
      projectType: (json['projectType'] as String?) ?? 'web',
    );
  }
}
