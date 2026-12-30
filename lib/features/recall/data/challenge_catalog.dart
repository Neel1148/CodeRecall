import '../../../shared/models/challenge.dart';

/// Built-in deterministic Recall challenges (works 100% offline).
abstract final class ChallengeCatalog {
  static const Challenge responsiveNavbar = Challenge(
    id: 'navbar',
    title: 'Responsive Navigation Bar',
    description:
        'Build a responsive navigation bar with a logo, three links, and a mobile menu.',
    requirements: [
      'Use a <nav> element containing a logo (e.g. .logo or brand link)',
      'Include at least 3 navigation links inside <nav> (excluding the logo if separate, or 3+ <a> links)',
      'Include a mobile menu toggle <button> inside <nav>',
      'Add a @media query in CSS for responsive mobile layout',
      'Clicking the toggle button in JS must toggle a class (like "open") or aria-expanded state',
    ],
    checks: [
      ChallengeCheck(
        id: 'has-nav',
        label: 'Contains a <nav> element',
        jsAssertion: 'return document.querySelector("nav") !== null;',
      ),
      ChallengeCheck(
        id: 'has-logo',
        label: 'Has a logo inside the navbar',
        jsAssertion: '''
          const nav = document.querySelector("nav");
          if (!nav) return false;
          const logo = nav.querySelector(".logo, .brand, [data-logo], h1, h2, span, a");
          return logo !== null && logo.textContent.trim().length > 0;
        ''',
      ),
      ChallengeCheck(
        id: 'three-links',
        label: 'Navbar contains at least 3 navigation links',
        jsAssertion: '''
          const nav = document.querySelector("nav");
          if (!nav) return false;
          const listLinks = nav.querySelectorAll("ul a, .nav-links a, .links a, .menu a");
          if (listLinks.length >= 3) return true;
          const allLinks = nav.querySelectorAll("a");
          return allLinks.length >= 3;
        ''',
      ),
      ChallengeCheck(
        id: 'mobile-button',
        label: 'Has a mobile menu toggle <button>',
        jsAssertion: '''
          const nav = document.querySelector("nav");
          if (!nav) return false;
          return nav.querySelector("button") !== null;
        ''',
      ),
      ChallengeCheck(
        id: 'responsive-toggle',
        label: 'Responsive @media rule & working mobile toggle',
        jsAssertion: '''
          const styleText = Array.from(document.querySelectorAll("style"))
            .map((s) => s.textContent || "")
            .join("\\n");
          const hasMedia = /@media\\s*\\(/i.test(styleText);
          if (!hasMedia) return false;

          const nav = document.querySelector("nav");
          const btn = nav ? nav.querySelector("button") : null;
          if (!btn) return false;

          const beforeNavClass = nav.className;
          const beforeAria = btn.getAttribute("aria-expanded");
          const linksEl = nav.querySelector("ul, .nav-links, .links, .menu");
          const beforeLinksClass = linksEl ? linksEl.className : "";

          btn.click();

          const afterNavClass = nav.className;
          const afterAria = btn.getAttribute("aria-expanded");
          const afterLinksClass = linksEl ? linksEl.className : "";

          return (
            beforeNavClass !== afterNavClass ||
            beforeAria !== afterAria ||
            beforeLinksClass !== afterLinksClass
          );
        ''',
      ),
    ],
    referenceHtml: '''<nav class="navbar">
  <a href="#" class="logo">CodeRecall</a>
  <button class="menu-btn" aria-expanded="false" aria-label="Toggle menu">☰</button>
  <ul class="nav-links">
    <li><a href="#home">Home</a></li>
    <li><a href="#learn">Learn</a></li>
    <li><a href="#recall">Recall</a></li>
  </ul>
</nav>''',
    referenceCss: '''* {
  box-sizing: border-box;
  margin: 0;
  padding: 0;
}

body {
  font-family: system-ui, sans-serif;
  background: #0b1020;
  color: #f8fafc;
}

.navbar {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 14px 20px;
  background: #141b2d;
  border-bottom: 1px solid #27324a;
  flex-wrap: wrap;
}

.logo {
  font-weight: 700;
  font-size: 18px;
  color: #8b5cf6;
  text-decoration: none;
}

.menu-btn {
  display: none;
  background: #1b2438;
  color: #f8fafc;
  border: 1px solid #27324a;
  border-radius: 6px;
  padding: 6px 10px;
  font-size: 16px;
}

.nav-links {
  display: flex;
  list-style: none;
  gap: 18px;
}

.nav-links a {
  color: #f8fafc;
  text-decoration: none;
  font-size: 14px;
}

@media (max-width: 640px) {
  .menu-btn {
    display: block;
  }

  .nav-links {
    display: none;
    width: 100%;
    flex-direction: column;
    padding-top: 12px;
    gap: 10px;
  }

  .nav-links.open {
    display: flex;
  }
}''',
    referenceJs: '''const menuBtn = document.querySelector('.menu-btn');
const navLinks = document.querySelector('.nav-links');

menuBtn.addEventListener('click', () => {
  const isOpen = navLinks.classList.toggle('open');
  menuBtn.setAttribute('aria-expanded', String(isOpen));
});''',
    easyHtml: '''<___ class="navbar">
  <a href="#" class="logo">CodeRecall</a>
  <button class="menu-btn" aria-expanded="false">☰</button>
  <ul class="nav-links">
    <li><a href="#home">___</a></li>
    <li><a href="#learn">___</a></li>
    <li><a href="#recall">___</a></li>
  </ul>
</___>''',
    easyCss: '''.navbar { display: flex; justify-content: space-between; }
.nav-links { display: flex; gap: 18px; }
@media (max-width: 640px) {
  .menu-btn { display: ___; }
  .nav-links { display: none; }
  .nav-links.___ { display: flex; }
}''',
    easyJs: '''const menuBtn = document.querySelector('.menu-btn');
const navLinks = document.querySelector('.nav-links');

menuBtn.addEventListener('___', () => {
  const isOpen = navLinks.classList.___('open');
  menuBtn.setAttribute('aria-expanded', String(isOpen));
});''',
    mediumHtml: '''<nav class="navbar">
  <!-- TODO: add logo, toggle button, and 3 nav links -->
</nav>''',
    mediumCss: '''.navbar {
  /* TODO: layout navbar with flex */
}
@media (max-width: 640px) {
  /* TODO: mobile styles */
}''',
    mediumJs: '''// TODO: toggle .open and aria-expanded on button click''',
  );

  static const Challenge loginForm = Challenge(
    id: 'login-form',
    title: 'Login Form',
    description:
        'Build a login form with email/password validation and status feedback.',
    requirements: [
      'Use a <form> element containing email and password <input> fields',
      'Include a submit <button type="submit"> inside the form',
      'Style the form, inputs, and status message cleanly in CSS',
      'Validate non-empty email and password length (>= 6 chars) on submit in JS',
      'Update a status message element when validation fails or succeeds',
    ],
    checks: [
      ChallengeCheck(
        id: 'has-form',
        label: 'Contains a <form> element',
        jsAssertion: 'return document.querySelector("form") !== null;',
      ),
      ChallengeCheck(
        id: 'has-inputs',
        label: 'Has email and password inputs',
        jsAssertion: '''
          const form = document.querySelector("form");
          if (!form) return false;
          const email = form.querySelector('input[type="email"], input[name="email"], input[type="text"]');
          const password = form.querySelector('input[type="password"]');
          return email !== null && password !== null;
        ''',
      ),
      ChallengeCheck(
        id: 'has-submit-btn',
        label: 'Has a submit button inside the form',
        jsAssertion: '''
          const form = document.querySelector("form");
          if (!form) return false;
          return form.querySelector('button[type="submit"], input[type="submit"]') !== null;
        ''',
      ),
      ChallengeCheck(
        id: 'invalid-submit-shows-error',
        label: 'Shows validation feedback on invalid submit',
        jsAssertion: '''
          const form = document.querySelector("form");
          const email = form ? form.querySelector('input[type="email"], input[name="email"], input[type="text"]') : null;
          const password = form ? form.querySelector('input[type="password"]') : null;
          const status = document.querySelector('.status, [role="status"], .error, .message');
          if (!form || !email || !password || !status) return false;
          email.value = "";
          password.value = "123";
          form.dispatchEvent(new Event("submit", { cancelable: true }));
          return status.textContent.trim().length > 0;
        ''',
      ),
      ChallengeCheck(
        id: 'valid-submit-succeeds',
        label: 'Shows success feedback on valid submit',
        jsAssertion: '''
          const form = document.querySelector("form");
          const email = form ? form.querySelector('input[type="email"], input[name="email"], input[type="text"]') : null;
          const password = form ? form.querySelector('input[type="password"]') : null;
          const status = document.querySelector('.status, [role="status"], .error, .message');
          if (!form || !email || !password || !status) return false;
          email.value = "";
          password.value = "123";
          form.dispatchEvent(new Event("submit", { cancelable: true }));
          const errText = status.textContent.trim();

          email.value = "dev@coderecall.app";
          password.value = "secret123";
          form.dispatchEvent(new Event("submit", { cancelable: true }));
          const okText = status.textContent.trim();
          return okText.length > 0 && okText !== errText;
        ''',
      ),
    ],
    referenceHtml: '''<form class="login-form" novalidate>
  <h2>Sign In</h2>
  <label for="email">Email</label>
  <input id="email" name="email" type="email" placeholder="you@example.com" required />
  <label for="password">Password</label>
  <input id="password" name="password" type="password" placeholder="••••••••" required />
  <button type="submit">Sign In</button>
  <p class="status" role="status"></p>
</form>''',
    referenceCss: '''body {
  font-family: system-ui, sans-serif;
  background: #0b1020;
  color: #f8fafc;
  display: grid;
  place-items: center;
  min-height: 100vh;
  margin: 0;
}

.login-form {
  width: 320px;
  padding: 24px;
  background: #141b2d;
  border: 1px solid #27324a;
  border-radius: 10px;
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.login-form input {
  padding: 10px;
  border-radius: 6px;
  border: 1px solid #27324a;
  background: #0b1020;
  color: #f8fafc;
}

.login-form input:focus {
  outline: 2px solid #8b5cf6;
}

.login-form button {
  margin-top: 6px;
  padding: 10px;
  border: 0;
  border-radius: 6px;
  background: #8b5cf6;
  color: #fff;
  font-weight: 700;
}

.status {
  min-height: 20px;
  font-size: 13px;
  color: #94a3b8;
}

.status.error { color: #f87171; }
.status.success { color: #34d399; }''',
    referenceJs: '''const form = document.querySelector('.login-form');
const emailInput = document.querySelector('#email');
const passwordInput = document.querySelector('#password');
const statusEl = document.querySelector('.status');

form.addEventListener('submit', (e) => {
  e.preventDefault();
  const email = emailInput.value.trim();
  const password = passwordInput.value;

  if (!email.includes('@') || password.length < 6) {
    statusEl.textContent = 'Enter a valid email and 6+ char password.';
    statusEl.className = 'status error';
    return;
  }

  statusEl.textContent = 'Signed in as ' + email;
  statusEl.className = 'status success';
});''',
    easyHtml: '''<___ class="login-form" novalidate>
  <input id="email" type="___" placeholder="Email" />
  <input id="password" type="___" placeholder="Password" />
  <button type="___">Sign In</button>
  <p class="status" role="status"></p>
</___>''',
    easyCss: '''.login-form { display: flex; flex-direction: column; gap: 10px; }
.status.___ { color: #f87171; }
.status.___ { color: #34d399; }''',
    easyJs: '''const form = document.querySelector('.login-form');
const statusEl = document.querySelector('.status');
form.addEventListener('___', (e) => {
  e.___();
  // TODO: validate email & password length >= 6
});''',
    mediumHtml: '''<form class="login-form">
  <!-- TODO: email, password, submit button, status -->
</form>''',
    mediumCss: '''.login-form {
  /* TODO: form layout */
}''',
    mediumJs: '''// TODO: handle submit and update .status''',
  );

  static const Challenge todoList = Challenge(
    id: 'todo-list',
    title: 'Todo List',
    description:
        'Build an interactive todo list that adds, toggles, and deletes tasks.',
    requirements: [
      'Include a text <input> and an add <button> (or <form>) to create tasks',
      'Render tasks inside a <ul> or <ol> list',
      'Submitting adds a new <li> item and clears the input (ignoring empty text)',
      'Clicking a task toggles a completed class (e.g. "done")',
      'Each task includes a delete <button> that removes its <li>',
    ],
    checks: [
      ChallengeCheck(
        id: 'has-input-and-list',
        label: 'Has task input, add button, and list',
        jsAssertion: '''
          const input = document.querySelector('input[type="text"], input:not([type])');
          const list = document.querySelector('ul, ol');
          const btn = document.querySelector('button');
          return input !== null && list !== null && btn !== null;
        ''',
      ),
      ChallengeCheck(
        id: 'add-todo',
        label: 'Adds a new task and clears the input',
        jsAssertion: '''
          const input = document.querySelector('input[type="text"], input:not([type])');
          const list = document.querySelector('ul, ol');
          const form = document.querySelector('form');
          const addBtn = document.querySelector('.add-btn, button[type="submit"], button');
          if (!input || !list || !addBtn) return false;
          const before = list.querySelectorAll('li').length;
          input.value = 'Write unit tests';
          if (form) {
            form.dispatchEvent(new Event('submit', { cancelable: true }));
          } else {
            addBtn.click();
          }
          const items = list.querySelectorAll('li');
          return items.length === before + 1 &&
            items[items.length - 1].textContent.includes('Write unit tests') &&
            input.value === '';
        ''',
      ),
      ChallengeCheck(
        id: 'ignores-empty',
        label: 'Ignores blank input submissions',
        jsAssertion: '''
          const input = document.querySelector('input[type="text"], input:not([type])');
          const list = document.querySelector('ul, ol');
          const form = document.querySelector('form');
          const addBtn = document.querySelector('.add-btn, button[type="submit"], button');
          if (!input || !list || !addBtn) return false;
          const before = list.querySelectorAll('li').length;
          input.value = '   ';
          if (form) {
            form.dispatchEvent(new Event('submit', { cancelable: true }));
          } else {
            addBtn.click();
          }
          return list.querySelectorAll('li').length === before;
        ''',
      ),
      ChallengeCheck(
        id: 'toggle-complete',
        label: 'Clicking a task toggles completed state',
        jsAssertion: '''
          const input = document.querySelector('input[type="text"], input:not([type])');
          const list = document.querySelector('ul, ol');
          const form = document.querySelector('form');
          const addBtn = document.querySelector('.add-btn, button[type="submit"], button');
          if (!input || !list || !addBtn) return false;
          input.value = 'Toggle me';
          if (form) {
            form.dispatchEvent(new Event('submit', { cancelable: true }));
          } else {
            addBtn.click();
          }
          const item = list.querySelector('li:last-child') || list.querySelectorAll('li')[list.querySelectorAll('li').length - 1];
          if (!item) return false;
          const target = item.querySelector('span, .label') || item;
          const beforeClass = item.className;
          target.click();
          return item.className !== beforeClass;
        ''',
      ),
      ChallengeCheck(
        id: 'delete-todo',
        label: 'Delete button removes the task item',
        jsAssertion: '''
          const input = document.querySelector('input[type="text"], input:not([type])');
          const list = document.querySelector('ul, ol');
          const form = document.querySelector('form');
          const addBtn = document.querySelector('.add-btn, button[type="submit"], button');
          if (!input || !list || !addBtn) return false;
          input.value = 'Delete me';
          if (form) {
            form.dispatchEvent(new Event('submit', { cancelable: true }));
          } else {
            addBtn.click();
          }
          const items = list.querySelectorAll('li');
          const countBefore = items.length;
          const last = items[items.length - 1];
          const delBtn = last ? last.querySelector('button') : null;
          if (!delBtn) return false;
          delBtn.click();
          return list.querySelectorAll('li').length === countBefore - 1;
        ''',
      ),
    ],
    referenceHtml: '''<main class="todo-app">
  <h2>Tasks</h2>
  <form class="todo-form">
    <input class="todo-input" type="text" placeholder="Add a task..." />
    <button class="add-btn" type="submit">Add</button>
  </form>
  <ul class="todo-list"></ul>
</main>''',
    referenceCss: '''body {
  font-family: system-ui, sans-serif;
  background: #0b1020;
  color: #f8fafc;
  padding: 24px;
}

.todo-app {
  max-width: 400px;
  margin: 0 auto;
  background: #141b2d;
  border: 1px solid #27324a;
  border-radius: 10px;
  padding: 20px;
}

.todo-form {
  display: flex;
  gap: 8px;
  margin: 12px 0;
}

.todo-input {
  flex: 1;
  padding: 8px 10px;
  border-radius: 6px;
  border: 1px solid #27324a;
  background: #0b1020;
  color: #f8fafc;
}

.add-btn {
  padding: 8px 14px;
  border: 0;
  border-radius: 6px;
  background: #8b5cf6;
  color: #fff;
  font-weight: 700;
}

.todo-list {
  list-style: none;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.todo-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 8px 10px;
  background: #1b2438;
  border-radius: 6px;
}

.todo-item.done span {
  text-decoration: line-through;
  color: #94a3b8;
}''',
    referenceJs: '''const form = document.querySelector('.todo-form');
const input = document.querySelector('.todo-input');
const list = document.querySelector('.todo-list');

form.addEventListener('submit', (e) => {
  e.preventDefault();
  const text = input.value.trim();
  if (!text) return;

  const li = document.createElement('li');
  li.className = 'todo-item';

  const span = document.createElement('span');
  span.textContent = text;
  span.addEventListener('click', () => {
    li.classList.toggle('done');
  });

  const delBtn = document.createElement('button');
  delBtn.type = 'button';
  delBtn.textContent = '×';
  delBtn.addEventListener('click', () => {
    li.remove();
  });

  li.appendChild(span);
  li.appendChild(delBtn);
  list.appendChild(li);
  input.value = '';
});''',
    easyHtml: '''<main class="todo-app">
  <form class="todo-form">
    <input class="todo-input" type="___" placeholder="Add a task..." />
    <button class="add-btn" type="submit">Add</button>
  </form>
  <___ class="todo-list"></___>
</main>''',
    easyCss: '''.todo-form { display: flex; gap: 8px; }
.todo-item.___ span { text-decoration: line-through; }''',
    easyJs: '''const form = document.querySelector('.todo-form');
const input = document.querySelector('.todo-input');
const list = document.querySelector('.todo-list');
form.addEventListener('submit', (e) => {
  e.preventDefault();
  const text = input.value.___();
  if (!text) return;
  // TODO: create <li> with toggle + delete button and clear input
});''',
    mediumHtml: '''<main class="todo-app">
  <form class="todo-form">
    <!-- TODO: input and add button -->
  </form>
  <ul class="todo-list"></ul>
</main>''',
    mediumCss: '''.todo-list {
  /* TODO: style list and .done state */
}''',
    mediumJs: '''// TODO: add, toggle, and delete todo items''',
  );

  static const Challenge cardGrid = Challenge(
    id: 'card-grid',
    title: 'Responsive Card Grid',
    description:
        'Build a responsive CSS Grid of cards with interactive bookmark buttons.',
    requirements: [
      'Use a grid container (.card-grid or .grid) with display: grid in CSS',
      'Include at least 3 .card items, each with a heading and description',
      'Add a @media query in CSS to adjust grid columns on smaller screens',
      'Include a bookmark/like <button> inside each card',
      'Clicking a card button toggles an active class or aria-pressed state in JS',
    ],
    checks: [
      ChallengeCheck(
        id: 'has-grid-container',
        label: 'Contains a grid container element',
        jsAssertion:
            'return document.querySelector(".card-grid, .grid, [data-grid]") !== null;',
      ),
      ChallengeCheck(
        id: 'three-cards',
        label: 'Contains at least 3 .card items',
        jsAssertion:
            'return document.querySelectorAll(".card, article").length >= 3;',
      ),
      ChallengeCheck(
        id: 'cards-have-content',
        label: 'Each card has a heading and text',
        jsAssertion: '''
          const cards = document.querySelectorAll(".card, article");
          if (cards.length < 3) return false;
          for (const card of cards) {
            const heading = card.querySelector("h1, h2, h3, h4");
            const desc = card.querySelector("p");
            if (!heading || !desc || !heading.textContent.trim() || !desc.textContent.trim()) {
              return false;
            }
          }
          return true;
        ''',
      ),
      ChallengeCheck(
        id: 'css-grid-and-media',
        label: 'Uses CSS Grid and a @media query',
        jsAssertion: '''
          const css = Array.from(document.querySelectorAll("style"))
            .map((s) => s.textContent || "")
            .join("\\n");
          return /display\\s*:\\s*grid/i.test(css) && /@media\\s*\\(/i.test(css);
        ''',
      ),
      ChallengeCheck(
        id: 'interactive-card-button',
        label: 'Card button toggles active state on click',
        jsAssertion: '''
          const card = document.querySelector(".card, article");
          const btn = card ? card.querySelector("button") : null;
          if (!btn) return false;
          const beforeClass = btn.className;
          const beforePressed = btn.getAttribute("aria-pressed");
          btn.click();
          return btn.className !== beforeClass ||
            btn.getAttribute("aria-pressed") !== beforePressed;
        ''',
      ),
    ],
    referenceHtml: '''<section class="card-grid">
  <article class="card">
    <h3>State Management</h3>
    <p>Keep UI derived from immutable state.</p>
    <button type="button" class="fav-btn" aria-pressed="false">Save</button>
  </article>
  <article class="card">
    <h3>Offline Storage</h3>
    <p>Persist user progress locally first.</p>
    <button type="button" class="fav-btn" aria-pressed="false">Save</button>
  </article>
  <article class="card">
    <h3>Spaced Recall</h3>
    <p>Review weak topics at optimal intervals.</p>
    <button type="button" class="fav-btn" aria-pressed="false">Save</button>
  </article>
</section>''',
    referenceCss: '''body {
  font-family: system-ui, sans-serif;
  background: #0b1020;
  color: #f8fafc;
  padding: 20px;
}

.card-grid {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 16px;
}

.card {
  background: #141b2d;
  border: 1px solid #27324a;
  border-radius: 10px;
  padding: 16px;
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.fav-btn {
  align-self: flex-start;
  padding: 6px 12px;
  border-radius: 6px;
  border: 1px solid #27324a;
  background: #1b2438;
  color: #f8fafc;
}

.fav-btn.saved {
  background: #8b5cf6;
  border-color: #8b5cf6;
}

@media (max-width: 720px) {
  .card-grid {
    grid-template-columns: 1fr;
  }
}''',
    referenceJs: '''document.querySelectorAll('.fav-btn').forEach((btn) => {
  btn.addEventListener('click', () => {
    const saved = btn.classList.toggle('saved');
    btn.setAttribute('aria-pressed', String(saved));
    btn.textContent = saved ? 'Saved' : 'Save';
  });
});''',
    easyHtml: '''<section class="card-grid">
  <article class="___">
    <h3>Topic 1</h3>
    <p>Description</p>
    <button type="button" class="fav-btn" aria-pressed="___">Save</button>
  </article>
  <!-- Add 2 more cards -->
</section>''',
    easyCss: '''.card-grid { display: ___; grid-template-columns: repeat(3, 1fr); gap: 16px; }
@media (max-width: 720px) {
  .card-grid { grid-template-columns: ___; }
}''',
    easyJs: '''document.querySelectorAll('.fav-btn').forEach((btn) => {
  btn.addEventListener('click', () => {
    const saved = btn.classList.___('saved');
    btn.setAttribute('aria-pressed', String(saved));
  });
});''',
    mediumHtml: '''<section class="card-grid">
  <!-- TODO: 3 .card items with heading, paragraph, and button -->
</section>''',
    mediumCss: '''.card-grid {
  display: grid;
  /* TODO: responsive columns */
}''',
    mediumJs: '''// TODO: toggle saved state on card buttons''',
  );

  static const Challenge modalDialog = Challenge(
    id: 'modal',
    title: 'Modal Dialog',
    description:
        'Build an accessible modal dialog with open and close controls.',
    requirements: [
      'Include a trigger <button> to open the modal',
      'Include a modal element (.modal or [role="dialog"]) hidden by default',
      'Include a close <button> inside the modal',
      'Clicking the open button shows the modal (e.g. "open" class & aria-hidden="false")',
      'Clicking the close button hides the modal again',
    ],
    checks: [
      ChallengeCheck(
        id: 'has-open-button',
        label: 'Has an open modal trigger <button>',
        jsAssertion:
            'return document.querySelector(".open-btn, [data-open-modal], button") !== null;',
      ),
      ChallengeCheck(
        id: 'has-modal-and-close',
        label: 'Has a modal element with a close <button>',
        jsAssertion: '''
          const modal = document.querySelector('.modal, [role="dialog"]');
          if (!modal) return false;
          return modal.querySelector('.close-btn, [data-close-modal], button') !== null;
        ''',
      ),
      ChallengeCheck(
        id: 'hidden-by-default',
        label: 'Modal is hidden initially',
        jsAssertion: '''
          const modal = document.querySelector('.modal, [role="dialog"]');
          if (!modal) return false;
          return !modal.classList.contains('open') &&
            modal.getAttribute('aria-hidden') !== 'false';
        ''',
      ),
      ChallengeCheck(
        id: 'opens-on-click',
        label: 'Clicking trigger opens the modal',
        jsAssertion: '''
          const openBtn = document.querySelector('.open-btn, [data-open-modal], button');
          const modal = document.querySelector('.modal, [role="dialog"]');
          if (!openBtn || !modal) return false;
          openBtn.click();
          return modal.classList.contains('open') ||
            modal.getAttribute('aria-hidden') === 'false';
        ''',
      ),
      ChallengeCheck(
        id: 'closes-on-click',
        label: 'Clicking close button hides the modal',
        jsAssertion: '''
          const openBtn = document.querySelector('.open-btn, [data-open-modal], button');
          const modal = document.querySelector('.modal, [role="dialog"]');
          const closeBtn = modal ? modal.querySelector('.close-btn, [data-close-modal], button') : null;
          if (!openBtn || !modal || !closeBtn) return false;
          openBtn.click();
          closeBtn.click();
          return !modal.classList.contains('open') &&
            modal.getAttribute('aria-hidden') !== 'false';
        ''',
      ),
    ],
    referenceHtml: '''<button type="button" class="open-btn">Open Modal</button>

<div class="modal" role="dialog" aria-modal="true" aria-hidden="true">
  <div class="modal-card">
    <h3>Confirm Action</h3>
    <p>Are you ready to submit your recall attempt?</p>
    <button type="button" class="close-btn">Close</button>
  </div>
</div>''',
    referenceCss: '''body {
  font-family: system-ui, sans-serif;
  background: #0b1020;
  color: #f8fafc;
  padding: 24px;
}

.open-btn, .close-btn {
  padding: 10px 16px;
  border: 0;
  border-radius: 6px;
  background: #8b5cf6;
  color: #fff;
  font-weight: 700;
}

.modal {
  display: none;
  position: fixed;
  inset: 0;
  background: rgba(0, 0, 0, 0.65);
  place-items: center;
}

.modal.open {
  display: grid;
}

.modal-card {
  width: 300px;
  padding: 20px;
  background: #141b2d;
  border: 1px solid #27324a;
  border-radius: 10px;
  display: flex;
  flex-direction: column;
  gap: 12px;
}''',
    referenceJs: '''const openBtn = document.querySelector('.open-btn');
const closeBtn = document.querySelector('.close-btn');
const modal = document.querySelector('.modal');

openBtn.addEventListener('click', () => {
  modal.classList.add('open');
  modal.setAttribute('aria-hidden', 'false');
});

closeBtn.addEventListener('click', () => {
  modal.classList.remove('open');
  modal.setAttribute('aria-hidden', 'true');
});''',
    easyHtml: '''<button type="button" class="open-btn">Open Modal</button>
<div class="___" role="dialog" aria-hidden="true">
  <div class="modal-card">
    <h3>Confirm</h3>
    <button type="button" class="close-btn">___</button>
  </div>
</div>''',
    easyCss: '''.modal { display: ___; position: fixed; inset: 0; }
.modal.___ { display: grid; }''',
    easyJs: '''const openBtn = document.querySelector('.open-btn');
const closeBtn = document.querySelector('.close-btn');
const modal = document.querySelector('.modal');
openBtn.addEventListener('click', () => {
  modal.classList.___('open');
  modal.setAttribute('aria-hidden', '___');
});''',
    mediumHtml: '''<button type="button" class="open-btn">Open Modal</button>
<div class="modal" role="dialog" aria-hidden="true">
  <!-- TODO: modal content and close button -->
</div>''',
    mediumCss: '''.modal {
  display: none;
  /* TODO: .modal.open */
}''',
    mediumJs: '''// TODO: open and close modal on button clicks''',
  );

  static const Challenge tabsComponent = Challenge(
    id: 'tabs',
    title: 'Tabs Component',
    description:
        'Build an interactive tabbed interface that switches active tabs and panels.',
    requirements: [
      'Include at least 3 tab <button> elements (.tab or [role="tab"])',
      'Include 3 matching tab panel elements (.tab-panel or [role="tabpanel"])',
      'Only one tab and one panel should be active at a time',
      'Style the active tab distinctly in CSS',
      'Clicking a tab activates that tab and its corresponding panel in JS',
    ],
    checks: [
      ChallengeCheck(
        id: 'three-tabs',
        label: 'Contains at least 3 tab buttons',
        jsAssertion:
            'return document.querySelectorAll(\'[role="tab"], .tab\').length >= 3;',
      ),
      ChallengeCheck(
        id: 'three-panels',
        label: 'Contains at least 3 tab panels',
        jsAssertion:
            'return document.querySelectorAll(\'[role="tabpanel"], .tab-panel\').length >= 3;',
      ),
      ChallengeCheck(
        id: 'single-initial-active',
        label: 'Only one tab is active initially',
        jsAssertion: '''
          const tabs = Array.from(document.querySelectorAll('[role="tab"], .tab'));
          const active = tabs.filter((t) =>
            t.classList.contains('active') || t.getAttribute('aria-selected') === 'true'
          );
          return active.length === 1;
        ''',
      ),
      ChallengeCheck(
        id: 'switches-tab-on-click',
        label: 'Clicking a tab moves active state to it',
        jsAssertion: '''
          const tabs = Array.from(document.querySelectorAll('[role="tab"], .tab'));
          if (tabs.length < 3) return false;
          tabs[1].click();
          const active = tabs.filter((t) =>
            t.classList.contains('active') || t.getAttribute('aria-selected') === 'true'
          );
          return active.length === 1 && active[0] === tabs[1];
        ''',
      ),
      ChallengeCheck(
        id: 'switches-panel-on-click',
        label: 'Clicking a tab activates its matching panel',
        jsAssertion: '''
          const tabs = Array.from(document.querySelectorAll('[role="tab"], .tab'));
          const panels = Array.from(document.querySelectorAll('[role="tabpanel"], .tab-panel'));
          if (tabs.length < 3 || panels.length < 3) return false;
          tabs[2].click();
          const activePanels = panels.filter((p) =>
            p.classList.contains('active') || !p.hasAttribute('hidden')
          );
          return activePanels.length === 1 && activePanels[0] === panels[2];
        ''',
      ),
    ],
    referenceHtml: '''<div class="tabs">
  <div class="tab-list" role="tablist">
    <button type="button" class="tab active" role="tab" aria-selected="true">HTML</button>
    <button type="button" class="tab" role="tab" aria-selected="false">CSS</button>
    <button type="button" class="tab" role="tab" aria-selected="false">JS</button>
  </div>
  <div class="tab-panel active" role="tabpanel">Semantic structure</div>
  <div class="tab-panel" role="tabpanel" hidden>Responsive styling</div>
  <div class="tab-panel" role="tabpanel" hidden>Interactive behavior</div>
</div>''',
    referenceCss: '''body {
  font-family: system-ui, sans-serif;
  background: #0b1020;
  color: #f8fafc;
  padding: 24px;
}

.tab-list {
  display: flex;
  gap: 8px;
  margin-bottom: 12px;
}

.tab {
  padding: 8px 14px;
  border: 1px solid #27324a;
  border-radius: 6px;
  background: #141b2d;
  color: #94a3b8;
}

.tab.active {
  background: #8b5cf6;
  border-color: #8b5cf6;
  color: #fff;
  font-weight: 700;
}

.tab-panel {
  display: none;
  padding: 16px;
  background: #141b2d;
  border: 1px solid #27324a;
  border-radius: 8px;
}

.tab-panel.active {
  display: block;
}''',
    referenceJs: '''const tabs = Array.from(document.querySelectorAll('.tab'));
const panels = Array.from(document.querySelectorAll('.tab-panel'));

tabs.forEach((tab, index) => {
  tab.addEventListener('click', () => {
    tabs.forEach((t, i) => {
      const isTarget = i === index;
      t.classList.toggle('active', isTarget);
      t.setAttribute('aria-selected', String(isTarget));
    });
    panels.forEach((p, i) => {
      const isTarget = i === index;
      p.classList.toggle('active', isTarget);
      if (isTarget) {
        p.removeAttribute('hidden');
      } else {
        p.setAttribute('hidden', '');
      }
    });
  });
});''',
    easyHtml: '''<div class="tabs">
  <div class="tab-list" role="tablist">
    <button type="button" class="tab active" role="___" aria-selected="true">HTML</button>
    <button type="button" class="tab" role="tab" aria-selected="___">CSS</button>
    <button type="button" class="tab" role="tab" aria-selected="false">JS</button>
  </div>
  <div class="tab-panel active" role="tabpanel">HTML content</div>
  <div class="tab-panel" role="tabpanel" ___>CSS content</div>
  <div class="tab-panel" role="tabpanel" hidden>JS content</div>
</div>''',
    easyCss: '''.tab.active { background: #8b5cf6; color: #fff; }
.tab-panel { display: ___; }
.tab-panel.___ { display: block; }''',
    easyJs: '''const tabs = Array.from(document.querySelectorAll('.tab'));
const panels = Array.from(document.querySelectorAll('.tab-panel'));
tabs.forEach((tab, index) => {
  tab.addEventListener('click', () => {
    // TODO: activate tab[index] and panels[index]
  });
});''',
    mediumHtml: '''<div class="tabs">
  <div class="tab-list" role="tablist">
    <!-- TODO: 3 tab buttons -->
  </div>
  <!-- TODO: 3 tab panels -->
</div>''',
    mediumCss: '''.tab-panel { display: none; }
.tab-panel.active { display: block; }''',
    mediumJs: '''// TODO: switch active tab and panel on click''',
  );

  static const Challenge flutterProfileCard = Challenge(
    id: 'flutter-card',
    title: 'Flutter Profile Card',
    kind: ChallengeKind.flutter,
    description:
        'Build a StatelessWidget with a Scaffold, AppBar, Card, Column, Text, and ElevatedButton.',
    requirements: [
      'Define a StatelessWidget with Widget build(BuildContext context)',
      'Return a Scaffold with an AppBar',
      'Include a Card wrapping a Column',
      'Display a Text widget inside the Column',
      'Include an ElevatedButton with an onPressed callback',
    ],
    checks: [
      ChallengeCheck(
        id: 'valid-dart-structure',
        label: 'Valid Dart syntax with Widget build(BuildContext context)',
      ),
      ChallengeCheck(
        id: 'has-scaffold-appbar',
        label: 'Uses Scaffold and AppBar',
        expectedOutput: r'Scaffold\s*\(.*AppBar\s*\(',
      ),
      ChallengeCheck(
        id: 'has-card-column',
        label: 'Uses Card with a Column child',
        expectedOutput: r'Card\s*\(.*Column\s*\(',
      ),
      ChallengeCheck(
        id: 'has-text',
        label: 'Contains a Text widget',
        expectedOutput: r'Text\s*\(',
      ),
      ChallengeCheck(
        id: 'has-button',
        label: 'Contains an ElevatedButton',
        expectedOutput: r'ElevatedButton\s*\(',
      ),
    ],
    referenceHtml: '',
    referenceCss: '',
    referenceJs: '''import 'package:flutter/material.dart';

class ProfileCard extends StatelessWidget {
  const ProfileCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('CodeRecall Learner'),
                ElevatedButton(
                  onPressed: () {},
                  child: const Text('Follow'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}''',
    easyJs: '''class ProfileCard extends StatelessWidget {
  const ProfileCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ___(
      appBar: ___(title: const Text('Profile')),
      body: Card(
        child: ___(
          children: [
            const ___('CodeRecall Learner'),
            ___(onPressed: () {}, child: const Text('Follow')),
          ],
        ),
      ),
    );
  }
}''',
    mediumJs: '''class ProfileCard extends StatelessWidget {
  const ProfileCard({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: Scaffold + AppBar + Card + Column + Text + ElevatedButton
    return const SizedBox();
  }
}''',
  );

  static const Challenge flutterRiverpodCounter = Challenge(
    id: 'flutter-riverpod',
    title: 'Flutter Riverpod Counter',
    kind: ChallengeKind.flutter,
    description:
        'Build a ConsumerWidget that watches a Riverpod provider and increments it on tap.',
    requirements: [
      'Extend ConsumerWidget with build(BuildContext context, WidgetRef ref)',
      'Subscribe to state using ref.watch(...)',
      'Return a Scaffold with a Text displaying the count',
      'Include an ElevatedButton using ref.read(...)',
    ],
    checks: [
      ChallengeCheck(
        id: 'valid-dart-structure',
        label: 'Valid Dart syntax with Widget build(BuildContext context, ...)',
      ),
      ChallengeCheck(
        id: 'uses-consumer-widget',
        label: 'Extends ConsumerWidget',
        expectedOutput: r'extends\s+ConsumerWidget',
      ),
      ChallengeCheck(
        id: 'uses-ref-watch',
        label: 'Watches state with ref.watch()',
        expectedOutput: r'ref\.watch\s*\(',
      ),
      ChallengeCheck(
        id: 'uses-ref-read-button',
        label: 'Updates state from ElevatedButton with ref.read()',
        expectedOutput: r'ElevatedButton\s*\(.*ref\.read\s*\(',
      ),
    ],
    referenceHtml: '',
    referenceCss: '',
    referenceJs: '''import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CounterScreen extends ConsumerWidget {
  const CounterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(counterProvider);
    return Scaffold(
      body: Column(
        children: [
          Text('Count: \$count'),
          ElevatedButton(
            onPressed: () => ref.read(counterProvider.notifier).increment(),
            child: const Text('Increment'),
          ),
        ],
      ),
    );
  }
}''',
    easyJs: '''class CounterScreen extends ___ {
  const CounterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.___(counterProvider);
    return Scaffold(
      body: Column(
        children: [
          Text('Count: \$count'),
          ElevatedButton(
            onPressed: () => ref.___(counterProvider.notifier).increment(),
            child: const Text('Increment'),
          ),
        ],
      ),
    );
  }
}''',
    mediumJs: '''class CounterScreen extends ConsumerWidget {
  const CounterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // TODO: ref.watch, Text, and ElevatedButton with ref.read
    return const Scaffold();
  }
}''',
  );

  static const Challenge expressEndpoint = Challenge(
    id: 'express-api',
    title: 'Express REST Endpoint',
    kind: ChallengeKind.backend,
    backendLanguage: 'express',
    description:
        'Create an Express GET /api/items route, simulate a request, and log the JSON response.',
    requirements: [
      'Initialize app with express()',
      'Define GET /api/items returning res.json({ items: ["dart", "node"] })',
      'Simulate GET /api/items with await app.simulate("GET", "/api/items")',
      'Log the simulated response with console.log(JSON.stringify(res))',
    ],
    checks: [
      ChallengeCheck(
        id: 'exit-zero',
        label: 'Runs cleanly in isolated worker (exit code 0)',
      ),
      ChallengeCheck(
        id: 'status-200',
        label: 'Simulated response returns HTTP 200',
        expectedOutput: r'"status"\s*:\s*200',
      ),
      ChallengeCheck(
        id: 'items-payload',
        label: 'Output contains items array with "dart"',
        expectedOutput: r'"items"\s*:\s*\[.*"dart"',
      ),
    ],
    referenceHtml: '',
    referenceCss: '',
    referenceJs: '''const app = express();

app.get('/api/items', (_req, res) => {
  res.json({ items: ['dart', 'node'] });
});

const res = await app.simulate('GET', '/api/items');
console.log(JSON.stringify(res));''',
    easyJs: '''const app = ___();

app.___('/api/items', (_req, res) => {
  res.json({ items: ['dart', 'node'] });
});

const res = await app.___('GET', '/api/items');
console.log(JSON.stringify(res));''',
    mediumJs: '''const app = express();
// TODO: register GET /api/items and simulate it with app.simulate''',
  );

  static const Challenge mongoCardsQuery = Challenge(
    id: 'mongo-query',
    title: 'Node & MongoDB Query',
    kind: ChallengeKind.backend,
    backendLanguage: 'mongodb',
    description:
        'Insert a card document into MongoDB, query it back, and log the JSON result.',
    requirements: [
      'Insert a document into db.collection("cards") with topic: "Recall"',
      'Query matching documents with db.collection("cards").find({ topic: "Recall" })',
      'Log the queried array using console.log(JSON.stringify(docs))',
    ],
    checks: [
      ChallengeCheck(
        id: 'exit-zero',
        label: 'Runs cleanly in isolated worker (exit code 0)',
      ),
      ChallengeCheck(
        id: 'has-topic',
        label: 'Output includes inserted "Recall" document',
        expectedOutput: r'"topic"\s*:\s*"Recall"',
      ),
    ],
    referenceHtml: '',
    referenceCss: '',
    referenceJs: '''await db.collection('cards').insertOne({
  topic: 'Recall',
  intervalDays: 1,
});

const docs = await db.collection('cards').find({ topic: 'Recall' });
console.log(JSON.stringify(docs));''',
    easyJs: '''await db.collection('cards').___({
  topic: 'Recall',
  intervalDays: 1,
});

const docs = await db.collection('cards').___({ topic: 'Recall' });
console.log(JSON.stringify(docs));''',
    mediumJs: '''// TODO: insertOne and find on db.collection('cards'), then console.log JSON''',
  );

  static List<Challenge> get all => const [
    responsiveNavbar,
    loginForm,
    todoList,
    cardGrid,
    modalDialog,
    tabsComponent,
    flutterProfileCard,
    flutterRiverpodCounter,
    expressEndpoint,
    mongoCardsQuery,
  ];

  static Challenge byId(String? id) {
    return all.firstWhere(
      (c) => c.id == id,
      orElse: () => responsiveNavbar,
    );
  }
}
