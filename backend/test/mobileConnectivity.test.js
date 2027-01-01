import test from 'node:test';
import assert from 'node:assert/strict';
import { getLanUrls } from '../src/utils/mobileConnectivity.js';

test('getLanUrls returns only non-internal IPv4 URLs for the configured port', () => {
  const urls = getLanUrls(4000);
  for (const url of urls) {
    assert.match(url, /^http:\/\/\d{1,3}(?:\.\d{1,3}){3}:4000$/);
    assert.ok(!url.includes('127.0.0.1'));
    assert.ok(!url.includes('169.254.'));
  }
});
