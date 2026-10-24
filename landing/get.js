/* Where a scan of the QR code (or any link to /get/) should land.
 *
 * An iPhone or iPad goes to the App Store, an Android phone to Google Play, and everyone else, or
 * anyone whose store link is not set yet, to the home page. Pure and loaded by landing/get/index.html
 * and by Node (tools/landing_page/test/get.test.js), the way calc.js is.
 */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.MolokheyaGet = factory();
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  // `touchMac` is true for an iPad that reports itself as a Mac (iPadOS 13 and later do) but has a touch screen.
  function platform(ua, touchMac) {
    var s = String(ua || '');
    if (/android/i.test(s)) return 'android';
    if (/iPhone|iPad|iPod/i.test(s) || touchMac) return 'ios';
    return 'other';
  }

  function pick(ua, urls, touchMac) {
    var u = urls || {};
    var p = platform(ua, touchMac);
    if (p === 'android' && u.play) return u.play;
    if (p === 'ios' && u.appStore) return u.appStore;
    return u.home;
  }

  return { platform: platform, pick: pick };
});
