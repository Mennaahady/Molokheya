/* Molokheya landing behaviour.
 *
 * Shared by landing/index.html and landing/ar/index.html. Extracted from the
 * English page's inline scripts on 2026-09-27, when the Arabic homepage was
 * built, for the same reason home.css was: two copies of a waitlist form that
 * writes to Firestore is two places for it to break differently.
 *
 * All user-facing text comes from COPY below. A page overrides it by setting
 * window.MOLOKHEYA_COPY before this module loads; anything it leaves out
 * falls back to the English string, so a missing key degrades to English
 * rather than to undefined.
 *
 * This is a module because the Firebase SDK is imported as one.
 */

const COPY = Object.assign({
  dishes: ['Koshari', 'Molokhia', 'Ful Medames', 'Mahshi', 'Fattah', 'Kofta', 'Sayadeya'],
  copied: 'Copied ',
  badEmail: 'That email address does not look right.',
  joined: 'You are on the list. Your 90 days of Molokheya+ are waiting when you sign up.',
  already: 'You are already on the list.',
  failed: 'Something went wrong. Please try again in a moment.',
}, window.MOLOKHEYA_COPY || {});

    // ---- nav: solid background once scrolled past the hero ----
    const nav = document.getElementById('nav');
    const navLinks = document.querySelectorAll('.nav-links a');
    const onScroll = () => {
      nav.classList.toggle('scrolled', window.scrollY > 60);
    };
    document.addEventListener('scroll', onScroll, { passive: true });
    onScroll();

    // ---- scroll-reveal ----
    const revealEls = document.querySelectorAll('.reveal, .steps');
    const revealObserver = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        if (entry.isIntersecting) {
          entry.target.classList.add('visible');
          revealObserver.unobserve(entry.target);
        }
      });
    }, { threshold: 0.15 });
    revealEls.forEach((el, i) => {
      el.style.transitionDelay = `${(i % 4) * 90}ms`;
      revealObserver.observe(el);
    });

    // ---- active nav link tracking ----
    const sections = ['features', 'how-it-works', 'plus'].map((id) => document.getElementById(id));
    const navObserver = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        const link = document.querySelector(`.nav-links a[data-nav="${entry.target.id}"]`);
        if (!link) return;
        if (entry.isIntersecting) {
          navLinks.forEach((l) => l.classList.remove('active'));
          link.classList.add('active');
        }
      });
    }, { threshold: 0.4 });
    sections.forEach((s) => s && navObserver.observe(s));

    // ---- dish name rotator ----
    const dishes = COPY.dishes;
    const dishEl = document.getElementById('dish-name');
    let dishIndex = 0;
    setInterval(() => {
      dishEl.classList.add('swap');
      setTimeout(() => {
        dishIndex = (dishIndex + 1) % dishes.length;
        dishEl.textContent = dishes[dishIndex];
        dishEl.classList.remove('swap');
      }, 260);
    }, 2400);

    // ---- CTA click tracking (GA4) ----
    document.querySelectorAll('[data-cta]').forEach((el) => {
      el.addEventListener('click', () => {
        if (typeof gtag === 'function') {
          gtag('event', 'open_app_click', { placement: el.dataset.cta });
        }
      });
    });

    // ---- support link: copy the address too, in case there's no default mail app ----
    const supportLink = document.getElementById('support-link');
    const toast = document.getElementById('toast');
    let toastTimer;
    function showToast(message) {
      toast.textContent = message;
      toast.classList.add('show');
      clearTimeout(toastTimer);
      toastTimer = setTimeout(() => toast.classList.remove('show'), 2600);
    }
    if (supportLink) {
      supportLink.addEventListener('click', () => {
        const email = 'support@molokheya-app.com';
        if (navigator.clipboard && navigator.clipboard.writeText) {
          navigator.clipboard.writeText(email).then(() => {
            showToast(COPY.copied + email);
          }).catch(() => {
            showToast(email);
          });
        } else {
          showToast(email);
        }
      });
    }

    import { initializeApp } from 'https://www.gstatic.com/firebasejs/10.12.2/firebase-app.js';
    import { getFirestore, doc, setDoc }
      from 'https://www.gstatic.com/firebasejs/10.12.2/firebase-firestore.js';

    const app = initializeApp({
      apiKey: 'AIzaSyCI2j2cokyvshgjQxueci49G3TYJod4Vh8',
      authDomain: 'molokheyaapp.firebaseapp.com',
      projectId: 'molokheyaapp',
      appId: '1:404650605740:web:aa4223908c81c51a87f309',
    });
    const db = getFirestore(app);

    const form = document.getElementById('waitlist-form');
    const input = document.getElementById('waitlist-email');
    const button = document.getElementById('waitlist-submit');
    const msg = document.getElementById('waitlist-msg');

    // Mirrors isValidWaitlistEntry in firestore.rules. Checking here too
    // turns a silent permission-denied into a sentence the visitor can act
    // on, rather than a button that appears to do nothing.
    const EMAIL = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

    function say(text, kind) {
      msg.textContent = text;
      msg.className = 'waitlist-msg ' + (kind || '');
    }

    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const email = input.value.trim();
      if (!EMAIL.test(email) || email.length < 4 || email.length > 199) {
        say(COPY.badEmail, 'err');
        input.focus();
        return;
      }

      button.disabled = true;
      say('');
      // The address is the document id, lowercased. That dedupes signups,
      // and it is what lets the app read back a single row later: the rule
      // allows a signed-in person to get their own address and nothing
      // else, so the reward can be granted without the list ever being
      // readable by anyone holding this key.
      const id = email.toLowerCase();
      try {
        await setDoc(doc(db, 'waitlist', id), {
          email: id,
          created_at: new Date().toISOString(),
        });
        form.hidden = true;
        say(COPY.joined, 'ok');
      } catch (error) {
        // create-only plus an existing id means this address already
        // joined, which is worth saying rather than calling it an error.
        if (error && error.code === 'permission-denied') {
          form.hidden = true;
          say(COPY.already, 'ok');
        } else {
          button.disabled = false;
          say(COPY.failed, 'err');
        }
      }
    });

    input.addEventListener('input', () => {
      if (msg.classList.contains('err')) say('');
    });

    // The form lives in a dialog so the offer is reachable from the hero
    // rather than only from a section most people never scroll to.
    const dialog = document.getElementById('wl-dialog');
    const open = () => {
      if (typeof dialog.showModal === 'function') {
        dialog.showModal();
      } else {
        // No <dialog> support: fall back to the section, which is still
        // on the page, rather than leaving the button doing nothing.
        document.getElementById('waitlist').scrollIntoView({behavior: 'smooth'});
        return;
      }
      if (!form.hidden) setTimeout(() => input.focus(), 50);
    };

    document.querySelectorAll('[data-open-waitlist]').forEach((el) => {
      el.addEventListener('click', open);
    });
    document.getElementById('wl-close').addEventListener('click', () => dialog.close());
    // Clicking the backdrop closes it: the dialog element itself fills the
    // viewport, so a click landing on it rather than on its contents is a
    // click outside the card.
    dialog.addEventListener('click', (event) => {
      if (event.target === dialog) dialog.close();
    });
