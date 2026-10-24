const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');

const get = require(path.join(__dirname, '..', '..', '..', 'landing', 'get.js'));

const IPHONE = 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1';
const IPAD = 'Mozilla/5.0 (iPad; CPU OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1';
const IPAD_AS_MAC = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Safari/605.1.15';
const ANDROID = 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';
const FB_ANDROID = 'Mozilla/5.0 (Linux; Android 13; SM-A546B) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/125.0 Mobile Safari/537.36 [FB_IAB/FB4A;FBAV/460.0]';
const DESKTOP = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36';
const MAC = IPAD_AS_MAC;

const BOTH = { play: 'https://play.example/app', appStore: 'https://apps.example/app', home: 'https://site.example/' };
const PLAY_ONLY = { play: 'https://play.example/app', appStore: null, home: 'https://site.example/' };
const NONE = { play: null, appStore: null, home: 'https://site.example/' };

test('an iPhone or iPad goes to the App Store, an Android phone to Google Play', () => {
  assert.equal(get.pick(IPHONE, BOTH), BOTH.appStore);
  assert.equal(get.pick(IPAD, BOTH), BOTH.appStore);
  assert.equal(get.pick(ANDROID, BOTH), BOTH.play);
  assert.equal(get.pick(FB_ANDROID, BOTH), BOTH.play, 'an in-app browser still says Android');
});

test('an iPad that calls itself a Mac is told apart by touch', () => {
  assert.equal(get.pick(IPAD_AS_MAC, BOTH, true), BOTH.appStore);
  assert.equal(get.pick(MAC, BOTH, false), BOTH.home);
});

test('a computer, or any phone whose store link is not set, goes to the home page', () => {
  assert.equal(get.pick(DESKTOP, BOTH), BOTH.home);
  assert.equal(get.pick(IPHONE, PLAY_ONLY), PLAY_ONLY.home);
  assert.equal(get.pick(ANDROID, PLAY_ONLY), PLAY_ONLY.play);
  assert.equal(get.pick(ANDROID, NONE), NONE.home);
  assert.equal(get.pick(IPHONE, NONE), NONE.home);
});

test('missing or odd input never throws and lands on the home page', () => {
  assert.equal(get.pick('', BOTH), BOTH.home);
  assert.equal(get.pick(undefined, BOTH), BOTH.home);
  assert.equal(get.pick(ANDROID, { home: 'https://site.example/' }), 'https://site.example/');
});

test('platform names', () => {
  assert.deepEqual([IPHONE, IPAD, ANDROID, DESKTOP].map((u) => get.platform(u)), ['ios', 'ios', 'android', 'other']);
});
