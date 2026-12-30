import { finalizeCourse, makeLesson, makeQuizQuestion } from './curriculumBuilder.js';

export const htmlCourse = finalizeCourse({
  id: 'course-html',
  slug: 'html',
  title: 'HTML5 Complete Mastery',
  language: 'html',
  difficulty: 'beginner',
  isPopular: true,
  iconKey: 'html',
  description:
    'Learn HTML from absolute zero to production-ready semantic markup, accessible forms, media embedding, SEO fundamentals, and real-world web pages.',
  whatYouLearn: [
    'Structure valid HTML5 documents from scratch',
    'Use headings, paragraphs, links, images, lists, and tables effectively',
    'Build accessible forms with native HTML5 validation',
    'Apply semantic HTML5 tags for SEO and screen readers',
    'Embed audio, video, and build real-world multi-section web pages',
  ],
  prerequisites: ['No prior coding experience required'],
  modules: [
    {
      id: 'html-mod-1',
      title: 'Introduction to HTML',
      description: 'Understand what HTML is, how browsers render it, and write your first webpage.',
      lessons: [
        makeLesson({
          id: 'html-1-1',
          title: 'What is HTML & How Browsers Read It',
          difficulty: 'beginner',
          estimatedMinutes: 10,
          objectives: [
            'Explain what HTML stands for and its role on the web',
            'Understand how web browsers parse HTML into a visual page',
            'Write and preview a basic HTML greeting',
          ],
          simpleExplanation:
            'HTML (HyperText Markup Language) is the skeleton of every website. Just like a blueprint tells builders where walls and doors go, HTML tells the browser where headings, paragraphs, images, and buttons belong.',
          detailedExplanation:
            'HTML is a declarative markup language, not a programming language with loops or math. You wrap content in angle-bracket tags such as <h1> and <p>. When a browser downloads an .html file, it parses these tags top-to-bottom into the Document Object Model (DOM) and paints them onto the screen.',
          syntaxExplanation:
            '<tagname>Content goes here</tagname>\nMost elements have an opening tag <tagname>, content inside, and a closing tag </tagname>.',
          codeExamples: [
            {
              title: 'Your First HTML Snippet',
              language: 'html',
              code: '<h1>Welcome to CodeRecall</h1>\n<p>HTML gives structure to every web page.</p>',
              expectedOutput: 'Large bold heading "Welcome to CodeRecall" followed by a paragraph.',
            },
          ],
          lineByLineExplanation: [
            { line: '<h1>Welcome to CodeRecall</h1>', explanation: 'Creates a top-level heading.' },
            { line: '<p>HTML gives structure to every web page.</p>', explanation: 'Creates a paragraph of body text.' },
          ],
          expectedOutput: 'Welcome to CodeRecall (large heading)\nHTML gives structure to every web page. (paragraph)',
          commonMistakes: [
            'Forgetting the forward slash in the closing tag, e.g. <h1>Title<h1> instead of <h1>Title</h1>.',
            'Expecting HTML alone to style colors and layouts—that is CSS’s job.',
          ],
          practicalExamples: [
            {
              title: 'Simple Hero Banner Markup',
              code: '<section>\n  <h1>Learn Web Development</h1>\n  <p>Start with clean HTML markup today.</p>\n</section>',
            },
          ],
          exercises: [
            {
              id: 'html-1-1-ex1',
              title: 'Create a Personal Intro',
              description: 'Write an <h1> with your name and a <p> describing what you want to build.',
              difficulty: 'beginner',
              language: 'html',
              starterCode: '<!-- Add your heading and paragraph below -->\n',
              expectedOutput: 'A heading with your name and a paragraph underneath.',
              hints: ['Use <h1>Your Name</h1> and <p>Your goal</p>.'],
              solutionCode: '<h1>Alex Rivera</h1>\n<p>I am learning HTML to build interactive web apps.</p>',
              solutionExplanation: 'The <h1> displays your name prominently and <p> holds your bio sentence.',
              validationRules: { requiredTags: ['h1', 'p'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-1-1-q1',
              question: 'What does HTML stand for?',
              options: [
                'HyperText Markup Language',
                'HighText Machine Language',
                'Hyperlink Text Management Logic',
                'Home Tool Markup Language',
              ],
              correctIndex: 0,
              explanation: 'HTML stands for HyperText Markup Language, the standard markup language for web pages.',
            }),
            makeQuizQuestion({
              id: 'html-1-1-q2',
              question: 'Which character marks a closing HTML tag?',
              options: ['\\ (backslash)', '/ (forward slash)', '! (exclamation)', '* (asterisk)'],
              correctIndex: 1,
              explanation: 'Closing tags always begin with </, such as </p> or </h1>.',
            }),
          ],
          summary: 'HTML provides the structural skeleton of web pages using opening and closing tags.',
        }),
      ],
    },
    {
      id: 'html-mod-2',
      title: 'HTML Document Structure',
      description: 'Master <!DOCTYPE html>, <html>, <head>, <meta>, <title>, and <body>.',
      lessons: [
        makeLesson({
          id: 'html-2-1',
          title: 'The Anatomy of an HTML5 Document',
          difficulty: 'beginner',
          estimatedMinutes: 12,
          objectives: [
            'Write a complete HTML5 boilerplate from memory',
            'Distinguish between <head> metadata and <body> visible content',
            'Set UTF-8 encoding and mobile viewport meta tags',
          ],
          simpleExplanation:
            'Every HTML page has two main sections: the <head> (the invisible brain containing the page title and settings) and the <body> (everything the visitor actually sees on screen).',
          detailedExplanation:
            'The <!DOCTYPE html> declaration tells the browser to use modern HTML5 standards mode. Inside <html>, <head> holds <meta charset="UTF-8">, viewport settings for mobile responsiveness, <title> for the browser tab, and stylesheet links. Everything rendered in the viewport lives inside <body>.',
          syntaxExplanation:
            '<!DOCTYPE html>\n<html lang="en">\n  <head>...</head>\n  <body>...</body>\n</html>',
          codeExamples: [
            {
              title: 'Standard HTML5 Boilerplate',
              language: 'html',
              code: '<!DOCTYPE html>\n<html lang="en">\n<head>\n  <meta charset="UTF-8" />\n  <meta name="viewport" content="width=device-width, initial-scale=1.0" />\n  <title>My Portfolio</title>\n</head>\n<body>\n  <h1>Hello World</h1>\n</body>\n</html>',
              expectedOutput: 'Browser tab titled "My Portfolio" and page body showing "Hello World".',
            },
          ],
          lineByLineExplanation: [
            { line: '<!DOCTYPE html>', explanation: 'Enables HTML5 standards mode.' },
            { line: '<html lang="en">', explanation: 'Root element specifying English language for accessibility and SEO.' },
            { line: '<meta charset="UTF-8" />', explanation: 'Supports all international characters and emojis.' },
            { line: '<title>My Portfolio</title>', explanation: 'Sets the browser tab title and bookmark name.' },
          ],
          expectedOutput: 'A valid HTML5 page displaying "Hello World" with tab title "My Portfolio".',
          commonMistakes: [
            'Putting visible <h1> or <p> elements inside <head> instead of <body>.',
            'Omitting the viewport meta tag, causing mobile browsers to zoom out.',
          ],
          practicalExamples: [
            {
              title: 'Landing Page Shell',
              code: '<!DOCTYPE html>\n<html lang="en">\n<head>\n  <meta charset="UTF-8" />\n  <title>CodeRecall Academy</title>\n</head>\n<body>\n  <main><h1>Start Learning</h1></main>\n</body>\n</html>',
            },
          ],
          exercises: [
            {
              id: 'html-2-1-ex1',
              title: 'Build a Valid HTML5 Page',
              description: 'Create a complete HTML5 document with a <title> of "Dev Profile" and an <h1> inside <body>.',
              difficulty: 'beginner',
              language: 'html',
              starterCode: '<!DOCTYPE html>\n<html lang="en">\n\n</html>',
              expectedOutput: 'Valid HTML5 document with title "Dev Profile" and heading in body.',
              hints: ['Add <head><title>Dev Profile</title></head> and <body><h1>...</h1></body>.'],
              solutionCode: '<!DOCTYPE html>\n<html lang="en">\n<head>\n  <meta charset="UTF-8" />\n  <title>Dev Profile</title>\n</head>\n<body>\n  <h1>Dev Profile</h1>\n</body>\n</html>',
              solutionExplanation: 'Metadata goes in <head>, visible heading goes in <body>.',
              validationRules: { requiredTags: ['head', 'title', 'body', 'h1'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-2-1-q1',
              question: 'Where should the <title> element be placed?',
              options: ['Inside <body>', 'Inside <head>', 'Before <!DOCTYPE html>', 'Inside <footer>'],
              correctIndex: 1,
              explanation: '<title> is document metadata and belongs inside <head>.',
            }),
            makeQuizQuestion({
              id: 'html-2-1-q2',
              question: 'What is the purpose of <!DOCTYPE html>?',
              options: [
                'It imports CSS',
                'It tells the browser to render in HTML5 standards mode',
                'It creates a heading',
                'It connects to a database',
              ],
              correctIndex: 1,
              explanation: '<!DOCTYPE html> triggers HTML5 standards mode so layouts render consistently.',
            }),
          ],
          summary: 'A valid HTML5 document starts with <!DOCTYPE html> and separates metadata (<head>) from visible content (<body>).',
        }),
      ],
    },
    {
      id: 'html-mod-3',
      title: 'HTML Tags and Elements',
      description: 'Learn block vs inline elements, nested elements, attributes, and void tags.',
      lessons: [
        makeLesson({
          id: 'html-3-1',
          title: 'Elements, Attributes, Block vs Inline',
          difficulty: 'beginner',
          estimatedMinutes: 12,
          objectives: [
            'Differentiate between tags, elements, and attributes',
            'Identify block-level vs inline elements',
            'Use void (self-closing) elements like <br> and <hr>',
          ],
          simpleExplanation:
            'Block elements (like <div> and <p>) take up the full width and start on a new line, like stacked boxes. Inline elements (like <span> and <strong>) sit side-by-side inside a line of text.',
          detailedExplanation:
            'An HTML element consists of the opening tag, attributes, content, and closing tag. Attributes live inside the opening tag as name="value" pairs (like class="badge" or id="hero"). Void elements such as <br>, <hr>, <img>, and <input> do not wrap content and have no closing tag.',
          syntaxExplanation:
            '<tag attribute="value">Content</tag>\n<hr /> <!-- Void element -->',
          codeExamples: [
            {
              title: 'Block vs Inline Elements',
              language: 'html',
              code: '<div class="card">\n  <p>Learning <strong>HTML</strong> is <span class="tag">fun</span>!</p>\n</div>',
              expectedOutput: 'A paragraph inside a div where "HTML" is bold and "fun" is inline.',
            },
          ],
          lineByLineExplanation: [
            { line: '<div class="card">', explanation: 'Block container with a class attribute.' },
            { line: '<strong>HTML</strong>', explanation: 'Inline semantic emphasis (bold).' },
            { line: '<span class="tag">fun</span>', explanation: 'Generic inline wrapper for styling part of text.' },
          ],
          expectedOutput: 'Learning HTML (bold) is fun!',
          commonMistakes: [
            'Improperly overlapping nested tags like <p><strong>text</p></strong>.',
            'Putting block elements inside inline elements.',
          ],
          practicalExamples: [
            {
              title: 'Status Badge Inline',
              code: '<p>Build Status: <span id="status">Passing</span></p>',
            },
          ],
          exercises: [
            {
              id: 'html-3-1-ex1',
              title: 'Nested Inline Formatting',
              description: 'Create a <p> containing <strong> and <em> to emphasize two different words.',
              difficulty: 'beginner',
              language: 'html',
              starterCode: '<p>Code daily and master the web.</p>',
              expectedOutput: 'Paragraph with bold and italicized emphasis.',
              hints: ['Wrap "daily" in <strong> and "master" in <em>.'],
              solutionCode: '<p>Code <strong>daily</strong> and <em>master</em> the web.</p>',
              solutionExplanation: '<strong> adds strong importance and <em> adds vocal/italic emphasis.',
              validationRules: { requiredTags: ['p', 'strong', 'em'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-3-1-q1',
              question: 'Which element is an inline element by default?',
              options: ['<div>', '<p>', '<span>', '<section>'],
              correctIndex: 2,
              explanation: '<span> is an inline element, whereas <div>, <p>, and <section> are block-level.',
            }),
          ],
          summary: 'Elements can be nested cleanly, customized with attributes, and behave as either block or inline.',
        }),
      ],
    },
    {
      id: 'html-mod-4',
      title: 'Headings and Paragraphs',
      description: 'Structure readable typography hierarchy with <h1>–<h6>, <p>, and <blockquote >.',
      lessons: [
        makeLesson({
          id: 'html-4-1',
          title: 'Heading Hierarchy (h1–h6) & Paragraphs',
          difficulty: 'beginner',
          estimatedMinutes: 10,
          objectives: [
            'Use <h1> through <h6> in logical hierarchical order',
            'Format readable paragraphs and line breaks',
          ],
          simpleExplanation:
            'Think of headings like a book outline: <h1> is the book title, <h2> are chapter titles, and <h3> are subsections. Never skip levels just to make text smaller.',
          detailedExplanation:
            'Screen readers and search engines rely on heading levels (h1 to h6) to build a table of contents. Use one primary <h1> per page, followed by <h2> for major sections and <h3> for nested topics.',
          syntaxExplanation: '<h1>Main Title</h1>\n<h2>Section</h2>\n<h3>Subsection</h3>\n<p>Body text.</p>',
          codeExamples: [
            {
              title: 'Article Hierarchy',
              language: 'html',
              code: '<article>\n  <h1>HTML Typography</h1>\n  <h2>Why Hierarchy Matters</h2>\n  <p>Clear headings help both readers and assistive tech.</p>\n</article>',
              expectedOutput: 'Main title, smaller section title, and body paragraph.',
            },
          ],
          lineByLineExplanation: [
            { line: '<h1>HTML Typography</h1>', explanation: 'Primary topic of the page.' },
            { line: '<h2>Why Hierarchy Matters</h2>', explanation: 'Sub-section heading.' },
          ],
          expectedOutput: 'Structured article with h1, h2, and p.',
          commonMistakes: ['Using <h1> multiple times for styling instead of CSS font-size.', 'Skipping from <h1> to <h4>.'],
          practicalExamples: [{ title: 'Blog Post Header', code: '<h1>10 CSS Tips</h1>\n<p>Published today</p>' }],
          exercises: [
            {
              id: 'html-4-1-ex1',
              title: 'Outline a Tutorial',
              description: 'Write an <h1>, an <h2>, an <h3>, and a <p> for a tutorial outline.',
              difficulty: 'beginner',
              language: 'html',
              starterCode: '',
              expectedOutput: 'Properly nested h1 -> h2 -> h3 -> p.',
              hints: ['Follow sequential heading levels without skipping.'],
              solutionCode: '<h1>Web Guide</h1>\n<h2>HTML Basics</h2>\n<h3>Headings</h3>\n<p>Use headings in order.</p>',
              solutionExplanation: 'Sequential heading levels preserve accessibility.',
              validationRules: { requiredTags: ['h1', 'h2', 'h3', 'p'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-4-1-q1',
              question: 'Which heading tag represents the highest-level heading?',
              options: ['<h6>', '<h1>', '<header>', '<title>'],
              correctIndex: 1,
              explanation: '<h1> is the top-level heading, while <h6> is the lowest.',
            }),
          ],
          summary: 'Use <h1>–<h6> sequentially to create an accessible, scannable document outline.',
        }),
      ],
    },
    {
      id: 'html-mod-5',
      title: 'Links and Images',
      description: 'Connect pages with <a> hyperlinks and embed responsive images with <img> and alt text.',
      lessons: [
        makeLesson({
          id: 'html-5-1',
          title: 'Hyperlinks (<a>) & Accessible Images (<img>)',
          difficulty: 'beginner',
          estimatedMinutes: 14,
          objectives: [
            'Create internal, external, and anchor links using <a href="...">',
            'Open external links safely with target="_blank" rel="noopener noreferrer"',
            'Embed images with src and descriptive alt text',
          ],
          simpleExplanation:
            'The <a> (anchor) tag turns text or buttons into clickable links, while <img> displays pictures. Always give <img> an alt description so screen readers—and users on slow connections—know what the image shows.',
          detailedExplanation:
            'Hyperlinks use href for the destination URL. External links using target="_blank" should include rel="noopener noreferrer" to prevent tabnabbing. The <img> void tag requires src (path or URL) and alt (alternative text).',
          syntaxExplanation:
            '<a href="https://example.com" target="_blank" rel="noopener noreferrer">Visit</a>\n<img src="logo.png" alt="CodeRecall Logo" width="120" />',
          codeExamples: [
            {
              title: 'Navigation Link & Image',
              language: 'html',
              code: '<a href="#projects">Jump to Projects</a>\n<img src="avatar.png" alt="Developer profile photo" width="96" />',
              expectedOutput: 'Clickable link "Jump to Projects" and an image with alt fallback.',
            },
          ],
          lineByLineExplanation: [
            { line: 'href="#projects"', explanation: 'Scrolls to the element with id="projects" on the same page.' },
            { line: 'alt="Developer profile photo"', explanation: 'Read aloud by screen readers and shown if the image fails to load.' },
          ],
          expectedOutput: 'Link and image rendered.',
          commonMistakes: [
            'Omitting the alt attribute on <img>.',
            'Using generic link text like "Click here" instead of descriptive text.',
          ],
          practicalExamples: [
            {
              title: 'Clickable Logo',
              code: '<a href="/"><img src="brand.svg" alt="CodeRecall Home" /></a>',
            },
          ],
          exercises: [
            {
              id: 'html-5-1-ex1',
              title: 'Build a Profile Link & Avatar',
              description: 'Add an <img> with src and alt, plus an <a> link to https://github.com.',
              difficulty: 'beginner',
              language: 'html',
              starterCode: '',
              expectedOutput: 'An image with alt text and an external link.',
              hints: ['Include href, target="_blank", and alt attributes.'],
              solutionCode: '<img src="avatar.png" alt="User avatar" />\n<a href="https://github.com" target="_blank" rel="noopener noreferrer">GitHub Profile</a>',
              solutionExplanation: 'Combines accessible <img> with a safe external <a> link.',
              validationRules: { requiredTags: ['img', 'a'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-5-1-q1',
              question: 'Which attribute specifies the destination URL of an <a> link?',
              options: ['src', 'href', 'link', 'url'],
              correctIndex: 1,
              explanation: '<a> uses href (Hypertext Reference), whereas <img> uses src.',
            }),
          ],
          summary: 'Links use <a href="..."> and images use <img src="..." alt="..."> for accessibility.',
        }),
      ],
    },
    {
      id: 'html-mod-6',
      title: 'Lists and Tables',
      description: 'Organize items with <ul>, <ol>, <li> and structured data with <table>, <thead>, <tbody>.',
      lessons: [
        makeLesson({
          id: 'html-6-1',
          title: 'Ordered/Unordered Lists & Semantic Tables',
          difficulty: 'beginner',
          estimatedMinutes: 14,
          objectives: [
            'Build bulleted (<ul>) and numbered (<ol>) lists',
            'Structure tabular data with <table>, <thead>, <tbody>, <tr>, <th>, and <td>',
          ],
          simpleExplanation:
            'Use <ul> when order doesn’t matter (a shopping list) and <ol> when steps must be followed in order (a recipe). Use <table> for rows and columns of data like a pricing comparison or leaderboard.',
          detailedExplanation:
            'Lists only allow <li> elements as direct children. Tables separate header rows (<thead> with <th>) from data rows (<tbody> with <td>) so browsers and screen readers can announce column headers for each cell.',
          syntaxExplanation:
            '<ul><li>Item</li></ul>\n<table><thead><tr><th>Col</th></tr></thead><tbody><tr><td>Val</td></tr></tbody></table>',
          codeExamples: [
            {
              title: 'Course Modules Table',
              language: 'html',
              code: '<table>\n  <thead>\n    <tr><th>Course</th><th>Level</th></tr>\n  </thead>\n  <tbody>\n    <tr><td>HTML5</td><td>Beginner</td></tr>\n    <tr><td>Flutter</td><td>All Levels</td></tr>\n  </tbody>\n</table>',
              expectedOutput: '2-column table with bold header row and 2 data rows.',
            },
          ],
          lineByLineExplanation: [
            { line: '<thead><tr><th>...</th></tr></thead>', explanation: 'Defines table column headers.' },
            { line: '<tbody><tr><td>...</td></tr></tbody>', explanation: 'Holds the data rows.' },
          ],
          expectedOutput: 'Formatted data table.',
          commonMistakes: ['Using <table> for page layout instead of CSS Grid/Flexbox.', 'Forgetting <tr> around <td> cells.'],
          practicalExamples: [{ title: 'Feature Checklist', code: '<ul><li>Offline lessons</li><li>AI Tutor</li></ul>' }],
          exercises: [
            {
              id: 'html-6-1-ex1',
              title: 'Create a 2-Row Leaderboard Table',
              description: 'Build a <table> with Name and XP headers and two player rows.',
              difficulty: 'beginner',
              language: 'html',
              starterCode: '<table>\n  <!-- Add thead and tbody -->\n</table>',
              expectedOutput: 'Table with Name and XP columns and 2 rows.',
              hints: ['Use <thead>, <tbody>, <tr>, <th>, and <td>.'],
              solutionCode: '<table>\n  <thead><tr><th>Name</th><th>XP</th></tr></thead>\n  <tbody>\n    <tr><td>Maya</td><td>1200</td></tr>\n    <tr><td>Liam</td><td>980</td></tr>\n  </tbody>\n</table>',
              solutionExplanation: 'Semantic <thead> and <tbody> keep table structure clean.',
              validationRules: { requiredTags: ['table', 'thead', 'tbody', 'th', 'td'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-6-1-q1',
              question: 'Which tag defines a header cell inside a table row?',
              options: ['<td>', '<th>', '<thead>', '<tr>'],
              correctIndex: 1,
              explanation: '<th> stands for table header cell; <td> is a standard data cell.',
            }),
          ],
          summary: 'Use <ul>/<ol> for lists and <table> with <thead>/<tbody> for structured data.',
        }),
      ],
    },
    {
      id: 'html-mod-7',
      title: 'HTML Forms',
      description: 'Collect user input with <form>, <label>, <input>, <textarea>, <select>, and <button>.',
      lessons: [
        makeLesson({
          id: 'html-7-1',
          title: 'Building Accessible Forms with Labels & Controls',
          difficulty: 'beginner',
          estimatedMinutes: 15,
          objectives: [
            'Connect <label for="..."> to <input id="...">',
            'Use action and method attributes on <form>',
            'Combine text inputs, textareas, select dropdowns, and submit buttons',
          ],
          simpleExplanation:
            'Forms are how users talk back to your website—logging in, searching, or posting a comment. Every input needs a <label> so users know what to type and can click the label to focus the box.',
          detailedExplanation:
            'Pairing <label for="email"> with <input id="email"> improves click targets and screen reader support. The name attribute determines the key sent when the form submits.',
          syntaxExplanation:
            '<form action="/submit" method="POST">\n  <label for="user">Username</label>\n  <input id="user" name="user" type="text" />\n  <button type="submit">Send</button>\n</form>',
          codeExamples: [
            {
              title: 'Contact Form',
              language: 'html',
              code: '<form>\n  <label for="name">Name</label>\n  <input id="name" name="name" type="text" placeholder="Ada Lovelace" />\n  <label for="msg">Message</label>\n  <textarea id="msg" name="msg" rows="3"></textarea>\n  <button type="submit">Send Message</button>\n</form>',
              expectedOutput: 'Labeled Name input, Message textarea, and Send Message button.',
            },
          ],
          lineByLineExplanation: [
            { line: '<label for="name">Name</label>', explanation: 'Links the label to the input with id="name".' },
            { line: '<button type="submit">', explanation: 'Submits the form when clicked or when Enter is pressed.' },
          ],
          expectedOutput: 'Interactive HTML form.',
          commonMistakes: ['Using placeholder instead of <label>.', 'Forgetting the name attribute on inputs.'],
          practicalExamples: [{ title: 'Course Filter Select', code: '<select name="level"><option value="beginner">Beginner</option><option value="pro">Advanced</option></select>' }],
          exercises: [
            {
              id: 'html-7-1-ex1',
              title: 'Create a Login Form',
              description: 'Build a <form> with labeled email and password inputs plus a submit button.',
              difficulty: 'beginner',
              language: 'html',
              starterCode: '<form>\n</form>',
              expectedOutput: 'Form with email, password, and submit button.',
              hints: ['Use type="email", type="password", and <label for="...">.'],
              solutionCode: '<form>\n  <label for="email">Email</label>\n  <input id="email" name="email" type="email" />\n  <label for="pw">Password</label>\n  <input id="pw" name="pw" type="password" />\n  <button type="submit">Sign In</button>\n</form>',
              solutionExplanation: 'Properly labeled inputs ensure usability and accessibility.',
              validationRules: { requiredTags: ['form', 'label', 'input', 'button'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-7-1-q1',
              question: 'Which attribute on <label> links it to an <input> element’s id?',
              options: ['name', 'for', 'target', 'bind'],
              correctIndex: 1,
              explanation: '<label for="id"> associates the label with the input whose id matches.',
            }),
          ],
          summary: 'Always pair <label for> with <input id> and include name attributes for form submission.',
        }),
      ],
    },
    {
      id: 'html-mod-8',
      title: 'Input Types and Validation',
      description: 'Use HTML5 input types (email, number, date, range) and built-in validation attributes.',
      lessons: [
        makeLesson({
          id: 'html-8-1',
          title: 'HTML5 Input Types & Native Constraint Validation',
          difficulty: 'intermediate',
          estimatedMinutes: 14,
          objectives: [
            'Choose the right input type: email, url, number, date, checkbox, radio',
            'Enforce client-side validation with required, minlength, max, and pattern',
          ],
          simpleExplanation:
            'HTML5 can validate emails, numbers, and required fields automatically before a single line of JavaScript runs—and it even opens the right mobile keyboard (like @ for email).',
          detailedExplanation:
            'Attributes like required, minlength, maxlength, min, max, step, and pattern (regex) leverage the browser’s built-in Constraint Validation API.',
          syntaxExplanation: '<input type="email" required />\n<input type="number" min="1" max="100" />',
          codeExamples: [
            {
              title: 'Validated Registration Fields',
              language: 'html',
              code: '<form>\n  <input type="email" required placeholder="you@domain.com" />\n  <input type="password" required minlength="8" placeholder="8+ chars" />\n  <input type="number" min="13" max="120" placeholder="Age" />\n  <button type="submit">Register</button>\n</form>',
              expectedOutput: 'Browser blocks submission if email is invalid or password < 8 chars.',
            },
          ],
          lineByLineExplanation: [
            { line: 'type="email" required', explanation: 'Requires a valid email format and non-empty value.' },
            { line: 'minlength="8"', explanation: 'Rejects passwords shorter than 8 characters.' },
          ],
          expectedOutput: 'Native browser validation tooltips on invalid submit.',
          commonMistakes: ['Relying only on HTML validation without server-side validation.'],
          practicalExamples: [{ title: 'Username Pattern', code: '<input type="text" pattern="[a-zA-Z0-9_]{3,16}" title="3-16 alphanumeric chars" required />' }],
          exercises: [
            {
              id: 'html-8-1-ex1',
              title: 'Validated Signup Input',
              description: 'Create a required email input and a required number input between 1 and 10.',
              difficulty: 'intermediate',
              language: 'html',
              starterCode: '<form>\n  <button type="submit">Go</button>\n</form>',
              expectedOutput: 'Form with validated email and bounded number input.',
              hints: ['Use required, type="email", min="1", max="10".'],
              solutionCode: '<form>\n  <input type="email" required />\n  <input type="number" min="1" max="10" required />\n  <button type="submit">Go</button>\n</form>',
              solutionExplanation: 'Native attributes prevent invalid values cleanly.',
              validationRules: { requiredTags: ['form', 'input'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-8-1-q1',
              question: 'Which attribute enforces a regular expression check on an <input>?',
              options: ['regex', 'validate', 'pattern', 'match'],
              correctIndex: 2,
              explanation: 'The pattern attribute accepts a regular expression that the input value must match.',
            }),
          ],
          summary: 'HTML5 input types and validation attributes improve UX and catch errors before JS runs.',
        }),
      ],
    },
    {
      id: 'html-mod-9',
      title: 'Semantic HTML',
      description: 'Replace generic <div> soup with <header>, <nav>, <main>, <article>, <section>, <aside>, <footer>.',
      lessons: [
        makeLesson({
          id: 'html-9-1',
          title: 'Semantic Landmarks & Meaningful Structure',
          difficulty: 'intermediate',
          estimatedMinutes: 14,
          objectives: [
            'Use <header>, <nav>, <main>, <section>, <article>, <aside>, and <footer>',
            'Explain how semantic landmarks help screen readers and search engines',
          ],
          simpleExplanation:
            'Instead of naming every room in a house "room" (<div>), semantic HTML labels them "kitchen" (<main>), "hallway" (<nav>), and "porch" (<header>).',
          detailedExplanation:
            'Semantic landmarks allow assistive technologies to jump directly to navigation (<nav>) or primary content (<main>). <article> represents self-contained syndicatable content, while <section> groups thematically related content.',
          syntaxExplanation: '<header>...</header>\n<nav>...</nav>\n<main><article>...</article></main>\n<footer>...</footer>',
          codeExamples: [
            {
              title: 'Semantic Blog Layout',
              language: 'html',
              code: '<header>\n  <nav><a href="/">Home</a> <a href="/courses">Courses</a></nav>\n</header>\n<main>\n  <article>\n    <h1>Semantic HTML</h1>\n    <p>Readable for humans and machines.</p>\n  </article>\n</main>\n<footer><p>© 2026 CodeRecall</p></footer>',
              expectedOutput: 'Clean semantic page with header, nav, main article, and footer.',
            },
          ],
          lineByLineExplanation: [
            { line: '<main>', explanation: 'Marks the dominant unique content of the page.' },
            { line: '<article>', explanation: 'Self-contained post or card that makes sense on its own.' },
          ],
          expectedOutput: 'Semantic page landmarks.',
          commonMistakes: ['Using multiple <main> elements on one page.', 'Using <div> for clickable buttons instead of <button>.'],
          practicalExamples: [{ title: 'Documentation Sidebar', code: '<main><section><h2>API</h2></section><aside><h3>Links</h3></aside></main>' }],
          exercises: [
            {
              id: 'html-9-1-ex1',
              title: 'Refactor Divs to Semantic Tags',
              description: 'Create a page skeleton using <header>, <nav>, <main>, and <footer>.',
              difficulty: 'intermediate',
              language: 'html',
              starterCode: '',
              expectedOutput: 'Header with nav, main content, and footer.',
              hints: ['Include all four semantic landmark tags.'],
              solutionCode: '<header><nav><a href="#">Home</a></nav></header>\n<main><h1>Welcome</h1></main>\n<footer><p>CodeRecall</p></footer>',
              solutionExplanation: 'Semantic landmarks replace generic div wrappers.',
              validationRules: { requiredTags: ['header', 'nav', 'main', 'footer'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-9-1-q1',
              question: 'Which tag should wrap the primary, unique content of a document?',
              options: ['<section>', '<main>', '<div id="main">', '<article>'],
              correctIndex: 1,
              explanation: '<main> is the landmark element for the primary content of the <body>.',
            }),
          ],
          summary: 'Semantic HTML makes markup self-documenting, accessible, and SEO-friendly.',
        }),
      ],
    },
    {
      id: 'html-mod-10',
      title: 'Audio and Video',
      description: 'Embed native media players with <audio>, <video>, <source>, controls, and captions.',
      lessons: [
        makeLesson({
          id: 'html-10-1',
          title: 'Embedding Native Audio & Video',
          difficulty: 'intermediate',
          estimatedMinutes: 12,
          objectives: [
            'Embed <video> and <audio> with controls and fallback <source> elements',
            'Add accessible captions using <track kind="captions">',
          ],
          simpleExplanation:
            'HTML5 lets you play audio and video directly in the browser without plugins. Adding the controls attribute gives users play, pause, and volume buttons automatically.',
          detailedExplanation:
            'Both <video> and <audio> support nested <source> tags for multiple formats (e.g., MP4 and WebM) so the browser picks the first format it supports. Autoplay videos should include muted to respect browser policies.',
          syntaxExplanation: '<video controls width="400"><source src="demo.mp4" type="video/mp4" /></video>',
          codeExamples: [
            {
              title: 'Accessible Video Player',
              language: 'html',
              code: '<video controls width="360" poster="thumb.jpg">\n  <source src="lesson.mp4" type="video/mp4" />\n  <track kind="captions" src="captions.vtt" srclang="en" label="English" />\n  Your browser does not support HTML5 video.\n</video>',
              expectedOutput: 'Video player with playback controls and caption toggle.',
            },
          ],
          lineByLineExplanation: [
            { line: 'controls', explanation: 'Renders native play/pause, timeline, and volume UI.' },
            { line: '<track kind="captions" ... />', explanation: 'Provides closed captions for accessibility.' },
          ],
          expectedOutput: 'Interactive HTML5 video player.',
          commonMistakes: ['Forgetting controls so the video appears as a static image.', 'Using autoplay without muted.'],
          practicalExamples: [{ title: 'Podcast Audio Clip', code: '<audio controls><source src="episode1.mp3" type="audio/mpeg" /></audio>' }],
          exercises: [
            {
              id: 'html-10-1-ex1',
              title: 'Create an Audio Player',
              description: 'Embed an <audio> element with controls and a <source> tag.',
              difficulty: 'intermediate',
              language: 'html',
              starterCode: '',
              expectedOutput: 'Audio player with controls.',
              hints: ['Include <audio controls><source src="..." type="audio/mpeg" /></audio>.'],
              solutionCode: '<audio controls>\n  <source src="intro.mp3" type="audio/mpeg" />\n</audio>',
              solutionExplanation: 'Native audio player with fallback text/sources.',
              validationRules: { requiredTags: ['audio', 'source'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-10-1-q1',
              question: 'Which attribute displays play/pause buttons on <video> and <audio>?',
              options: ['player', 'controls', 'ui', 'interactive'],
              correctIndex: 1,
              explanation: 'The boolean controls attribute enables browser playback controls.',
            }),
          ],
          summary: 'Use <video> and <audio> with controls, multiple <source> formats, and <track> captions.',
        }),
      ],
    },
    {
      id: 'html-mod-11',
      title: 'HTML5 Features',
      description: 'Explore <details>/<summary>, <dialog>, data-* attributes, <progress>, and <canvas>.',
      lessons: [
        makeLesson({
          id: 'html-11-1',
          title: 'Interactive HTML5 Elements & data-* Attributes',
          difficulty: 'intermediate',
          estimatedMinutes: 14,
          objectives: [
            'Build zero-JS accordions with <details> and <summary>',
            'Attach custom metadata using data-* attributes',
            'Display progress with <progress>',
          ],
          simpleExplanation:
            'HTML5 includes interactive widgets out of the box! <details> creates an expandable FAQ item without any JavaScript, and data-* attributes let you store extra info right on an element.',
          detailedExplanation:
            'Custom data-* attributes (like data-lesson-id="html-11-1") are accessible in JavaScript via element.dataset.lessonId. Native <details> and <dialog> reduce reliance on heavy UI libraries.',
          syntaxExplanation: '<details><summary>Click to expand</summary><p>Hidden answer</p></details>',
          codeExamples: [
            {
              title: 'FAQ Accordion & Progress Bar',
              language: 'html',
              code: '<details data-topic="html5">\n  <summary>What is a data-* attribute?</summary>\n  <p>It stores custom data directly on HTML elements for JavaScript.</p>\n</details>\n<progress value="75" max="100">75%</progress>',
              expectedOutput: 'Expandable FAQ item and a 75% progress bar.',
            },
          ],
          lineByLineExplanation: [
            { line: '<details><summary>...</summary>', explanation: 'Toggles visibility of child content on click.' },
            { line: 'data-topic="html5"', explanation: 'Custom attribute readable via element.dataset.topic.' },
          ],
          expectedOutput: 'Interactive accordion and progress indicator.',
          commonMistakes: ['Putting interactive buttons inside <summary> incorrectly.'],
          practicalExamples: [{ title: 'Course Completion Meter', code: '<label for="p">Course:</label> <progress id="p" value="8" max="14"></progress>' }],
          exercises: [
            {
              id: 'html-11-1-ex1',
              title: 'Build a Native FAQ',
              description: 'Create a <details> accordion with a <summary> question and <p> answer.',
              difficulty: 'intermediate',
              language: 'html',
              starterCode: '',
              expectedOutput: 'Collapsible FAQ item.',
              hints: ['Wrap <summary> and <p> inside <details>.'],
              solutionCode: '<details>\n  <summary>Is HTML5 free?</summary>\n  <p>Yes, HTML5 is an open web standard.</p>\n</details>',
              solutionExplanation: 'Native disclosure widget works with keyboard and mouse automatically.',
              validationRules: { requiredTags: ['details', 'summary', 'p'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-11-1-q1',
              question: 'Which HTML5 pair creates a native collapsible accordion without JavaScript?',
              options: ['<accordion> and <item>', '<details> and <summary>', '<toggle> and <label>', '<collapse> and <title>'],
              correctIndex: 1,
              explanation: '<details> with a <summary> child creates a native disclosure widget.',
            }),
          ],
          summary: 'Modern HTML5 provides native disclosure, progress, dialog, and data-* capabilities.',
        }),
      ],
    },
    {
      id: 'html-mod-12',
      title: 'SEO Fundamentals',
      description: 'Optimize pages with meta descriptions, Open Graph tags, canonical URLs, and clean headings.',
      lessons: [
        makeLesson({
          id: 'html-12-1',
          title: 'Meta Tags, Open Graph & Search Engine Structure',
          difficulty: 'intermediate',
          estimatedMinutes: 12,
          objectives: [
            'Write effective <title> and <meta name="description"> tags',
            'Add Open Graph (og:title, og:description) tags for rich link previews',
            'Structure headings and alt text for search crawlers',
          ],
          simpleExplanation:
            'SEO (Search Engine Optimization) helps Google and social apps understand your page. Good <title> and <meta name="description"> tags act like your page’s business card in search results.',
          detailedExplanation:
            'Search crawlers inspect <title>, <meta name="description">, canonical <link rel="canonical">, semantic landmarks, and <h1> hierarchy. Social platforms read Open Graph <meta property="og:..."> tags to render preview cards.',
          syntaxExplanation: '<meta name="description" content="Concise 150-char summary" />\n<meta property="og:title" content="Page Title" />',
          codeExamples: [
            {
              title: 'SEO-Ready <head>',
              language: 'html',
              code: '<head>\n  <meta charset="UTF-8" />\n  <title>Learn HTML5 | CodeRecall Academy</title>\n  <meta name="description" content="Master HTML5 from beginner to advanced with interactive exercises." />\n  <meta property="og:title" content="Learn HTML5 | CodeRecall Academy" />\n  <link rel="canonical" href="https://coderecall.dev/courses/html" />\n</head>',
              expectedOutput: 'Head metadata optimized for search snippets and social previews.',
            },
          ],
          lineByLineExplanation: [
            { line: 'name="description"', explanation: 'Often displayed as the snippet under your link in search results.' },
            { line: 'rel="canonical"', explanation: 'Prevents duplicate-content penalties by declaring the preferred URL.' },
          ],
          expectedOutput: 'Metadata configured in <head>.',
          commonMistakes: ['Duplicate titles across every page.', 'Keyword stuffing instead of clear descriptions.'],
          practicalExamples: [{ title: 'Product Page Meta', code: '<meta name="description" content="Buy ergonomic mechanical keyboards with free shipping." />' }],
          exercises: [
            {
              id: 'html-12-1-ex1',
              title: 'Add SEO Meta Tags',
              description: 'Write a <head> containing a descriptive <title> and <meta name="description">.',
              difficulty: 'intermediate',
              language: 'html',
              starterCode: '<head>\n</head>',
              expectedOutput: 'Head with title and meta description.',
              hints: ['Keep description concise and relevant.'],
              solutionCode: '<head>\n  <title>Frontend Portfolio | Alex</title>\n  <meta name="description" content="Portfolio showcasing HTML, CSS, and JavaScript projects." />\n</head>',
              solutionExplanation: 'Search engines use both title and meta description to index and display pages.',
              validationRules: { requiredTags: ['head', 'title', 'meta'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-12-1-q1',
              question: 'Which meta tag controls the summary snippet often shown in search results?',
              options: ['<meta name="keywords">', '<meta name="description">', '<meta name="viewport">', '<meta charset="UTF-8">'],
              correctIndex: 1,
              explanation: 'Search engines commonly display <meta name="description"> below the page title.',
            }),
          ],
          summary: 'Clean semantic HTML paired with accurate <title>, description, and Open Graph tags boosts SEO.',
        }),
      ],
    },
    {
      id: 'html-mod-13',
      title: 'Accessibility',
      description: 'Build inclusive websites using ARIA roles, keyboard focus, alt text, and contrast-friendly markup.',
      lessons: [
        makeLesson({
          id: 'html-13-1',
          title: 'Web Accessibility (a11y) & ARIA Essentials',
          difficulty: 'advanced',
          estimatedMinutes: 15,
          objectives: [
            'Apply native interactive elements (<button>, <a>) for keyboard navigation',
            'Use aria-label, aria-expanded, and role when native semantics need context',
            'Verify alt text and form label associations',
          ],
          simpleExplanation:
            'Accessibility (often shortened to a11y) ensures everyone—including people using screen readers or only a keyboard—can use your site. Rule #1 of ARIA: always prefer a native <button> over a <div onclick>.',
          detailedExplanation:
            'Native <button> and <a href> elements automatically receive keyboard focus (Tab), respond to Enter/Space, and announce their role. Use aria-label for icon-only buttons and aria-live="polite" for dynamic status updates.',
          syntaxExplanation: '<button aria-label="Close modal" aria-expanded="false">✕</button>',
          codeExamples: [
            {
              title: 'Accessible Icon Button & Status Region',
              language: 'html',
              code: '<button type="button" aria-label="Toggle navigation menu" aria-expanded="false">☰</button>\n<div role="status" aria-live="polite">Saved successfully</div>',
              expectedOutput: 'Screen reader announces button purpose and live status updates.',
            },
          ],
          lineByLineExplanation: [
            { line: 'aria-label="Toggle navigation menu"', explanation: 'Gives a clear spoken name to an icon-only button.' },
            { line: 'aria-live="polite"', explanation: 'Announces dynamic updates when the user is idle.' },
          ],
          expectedOutput: 'Keyboard-accessible and screen-reader-friendly controls.',
          commonMistakes: ['Using <div role="button"> without keyboard handlers.', 'Removing focus outlines without providing a visible alternative.'],
          practicalExamples: [{ title: 'Skip to Content Link', code: '<a href="#main-content" class="skip-link">Skip to main content</a>' }],
          exercises: [
            {
              id: 'html-13-1-ex1',
              title: 'Make an Icon Button Accessible',
              description: 'Create a <button> with type="button" and an aria-label describing its action.',
              difficulty: 'advanced',
              language: 'html',
              starterCode: '<button>🔍</button>',
              expectedOutput: 'Accessible search button with aria-label.',
              hints: ['Add type="button" and aria-label="Search courses".'],
              solutionCode: '<button type="button" aria-label="Search courses">🔍</button>',
              solutionExplanation: 'Screen readers read "Search courses, button" instead of just an emoji.',
              validationRules: { requiredTags: ['button'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-13-1-q1',
              question: 'What is the best element to use for an interactive action like opening a modal?',
              options: ['<div onclick="...">', '<span role="button">', '<button type="button">', '<p tabindex="0">'],
              correctIndex: 2,
              explanation: 'Native <button> provides built-in keyboard, focus, and screen reader support.',
            }),
          ],
          summary: 'Prefer native semantic elements first, and use ARIA attributes to clarify icon controls and live updates.',
        }),
      ],
    },
    {
      id: 'html-mod-14',
      title: 'Real-world HTML Projects',
      description: 'Apply everything you learned to build a complete semantic Developer Portfolio page.',
      isProjectModule: true,
      lessons: [
        makeLesson({
          id: 'html-14-1',
          title: 'Project: Semantic Developer Portfolio Page',
          difficulty: 'advanced',
          estimatedMinutes: 25,
          objectives: [
            'Combine semantic landmarks, navigation, tables, and validated forms in one project',
            'Ensure 100% accessible headings, alt text, and labels',
          ],
          simpleExplanation:
            'Now it is time to assemble all your HTML skills into a real Developer Portfolio page with a header, hero section, skills list, project table, and contact form.',
          detailedExplanation:
            'A production HTML page organizes navigation in <header>/<nav>, main content in <main> with distinct <section> blocks, structured project data in <table>, and an accessible <form> for inquiries.',
          syntaxExplanation: '<!DOCTYPE html> -> <head> -> <body> -> <header> + <main> + <footer>',
          codeExamples: [
            {
              title: 'Portfolio Blueprint',
              language: 'html',
              code: '<!DOCTYPE html>\n<html lang="en">\n<head>\n  <meta charset="UTF-8" />\n  <title>Dev Portfolio</title>\n</head>\n<body>\n  <header>\n    <nav><a href="#about">About</a> <a href="#contact">Contact</a></nav>\n  </header>\n  <main>\n    <section id="about"><h1>Alex Dev</h1><p>Full-stack & Flutter learner.</p></section>\n    <section id="contact">\n      <h2>Contact</h2>\n      <form>\n        <label for="email">Email</label>\n        <input id="email" type="email" required />\n        <button type="submit">Send</button>\n      </form>\n    </section>\n  </main>\n  <footer><p>Built with Semantic HTML5</p></footer>\n</body>\n</html>',
              expectedOutput: 'Complete semantic portfolio webpage.',
            },
          ],
          lineByLineExplanation: [
            { line: '<header><nav>...</nav></header>', explanation: 'Top navigation landmark.' },
            { line: '<main><section id="about">...</section>', explanation: 'Organized content sections.' },
          ],
          expectedOutput: 'Full multi-section portfolio page.',
          commonMistakes: ['Missing <main> or skipping heading levels inside sections.'],
          practicalExamples: [{ title: 'Project Showcase Card', code: '<article><h3>Weather App</h3><p>Built with Flutter & REST APIs.</p></article>' }],
          exercises: [
            {
              id: 'html-14-1-ex1',
              title: 'Complete Portfolio Page',
              description: 'Build a semantic portfolio with <header>, <nav>, <main>, a <section>, a <form>, and <footer>.',
              difficulty: 'advanced',
              language: 'html',
              starterCode: '<!DOCTYPE html>\n<html lang="en">\n<body>\n  <!-- Build your portfolio here -->\n</body>\n</html>',
              expectedOutput: 'Complete semantic HTML5 portfolio.',
              hints: ['Include header, nav, main, section, form, and footer.'],
              solutionCode: '<!DOCTYPE html>\n<html lang="en">\n<body>\n  <header><nav><a href="#work">Work</a></nav></header>\n  <main>\n    <section id="work"><h1>Portfolio</h1><p>Projects</p></section>\n    <form><label for="e">Email</label><input id="e" type="email" required /><button type="submit">Send</button></form>\n  </main>\n  <footer><p>© 2026</p></footer>\n</body>\n</html>',
              solutionExplanation: 'Combines all core HTML5 concepts into one clean document.',
              validationRules: { requiredTags: ['header', 'nav', 'main', 'section', 'form', 'footer'] },
            },
          ],
          quiz: [
            makeQuizQuestion({
              id: 'html-14-1-q1',
              question: 'Which combination best structures a multi-section portfolio page?',
              options: [
                'Nested <div> tags for everything',
                '<header>, <nav>, <main> with <section>s, and <footer>',
                'Using <table> for the entire page layout',
                'Putting content inside <head>',
              ],
              correctIndex: 1,
              explanation: 'Semantic landmarks (<header>, <nav>, <main>, <section>, <footer>) create clean, accessible structure.',
            }),
          ],
          summary: 'Congratulations! You completed the HTML5 Mastery course and built a semantic portfolio.',
        }),
      ],
    },
  ],
});
