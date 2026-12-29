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
  );

  static List<Challenge> get all => const [responsiveNavbar];

  static Challenge byId(String? id) {
    return all.firstWhere(
      (c) => c.id == id,
      orElse: () => responsiveNavbar,
    );
  }
}
