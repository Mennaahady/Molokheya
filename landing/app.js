/* Molokheya landing behaviour.
 *
 * Shared by landing/index.html and landing/ar/index.html. Two jobs only:
 * count clicks on the store and app buttons in GA4, and copy the support
 * address when the support link is used.
 *
 * The waitlist form, its dialog and the Firebase SDK that wrote to Firestore
 * were removed when the apps launched. The Firestore rule and the existing
 * waitlist entries stay until every 90-day Molokheya+ grant has been applied,
 * because the offer promised to add it automatically when someone signed up
 * with the address they had left. Do not delete the rule before that.
 *
 * Text comes from window.MOLOKHEYA_COPY, set inline by each page; anything it
 * leaves out falls back to the English string.
 */

const COPY = Object.assign({ copied: 'Copied ' }, window.MOLOKHEYA_COPY || {});

// ---- CTA click tracking (GA4) ----
document.querySelectorAll('[data-cta]').forEach((el) => {
  el.addEventListener('click', () => {
    if (typeof gtag === 'function') {
      gtag('event', 'open_app_click', { placement: el.dataset.cta });
    }
  });
});

// ---- support link: copy the address too, in case there is no default mail app ----
const supportLink = document.getElementById('support-link');
const toast = document.getElementById('toast');
let toastTimer;

function showToast(message) {
  toast.textContent = message;
  toast.classList.add('show');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => toast.classList.remove('show'), 2600);
}

if (supportLink && toast) {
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
