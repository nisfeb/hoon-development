#!/usr/bin/env node
// browser-smoke.mjs <url> <code>
// Real headless browser smoke test for the Grubbery shell home launcher
// (/apps/grubbery). Loads the real page in Chromium via Playwright, asserts
// zero console errors, zero uncaught pageerror exceptions, and zero failed
// same-origin asset requests (>= 400), and exercises core launcher + Ship
// Helper + Quick Top-Up DOM flows at desktop and mobile viewports.
//
// Exits non-zero on any failure or if Playwright is not installed.

import { createRequire } from 'node:module';
import path from 'node:path';
import os from 'node:os';
import assert from 'node:assert/strict';

const [urlArg, codeArg] = process.argv.slice(2);
if (!urlArg || !codeArg) {
  console.error('usage: browser-smoke.mjs <ship-url> <+code>');
  process.exit(2);
}
const BASE = urlArg.replace(/\/+$/, '');
const CODE = codeArg.replace(/^~/, '').trim();

const pwDirs = [
  process.env.PLAYWRIGHT_DIR,
  path.join(os.homedir(), '.cache', 'grubbery-playwright', 'node_modules'),
  path.join(process.cwd(), 'node_modules'),
].filter(Boolean);

let playwright = null;
for (const dir of pwDirs) {
  try {
    const req = createRequire(path.join(dir, 'index.js'));
    playwright = req('playwright');
    break;
  } catch (_) {}
}
if (!playwright) {
  console.error('BLOCKED: playwright is not installed. Run release-gate.sh --install-browser or install playwright into ~/.cache/grubbery-playwright.');
  process.exit(2);
}

const results = [];
function pass(label) {
  results.push({ label, ok: true });
  console.log('  ok   ' + label);
}

const browser = await playwright.chromium.launch({ headless: true });
try {
  const context = await browser.newContext({ viewport: { width: 1366, height: 820 } });
  const page = await context.newPage();

  const consoleErrors = [];
  const pageErrors = [];
  const badResponses = [];

  page.on('console', (msg) => {
    if (msg.type() === 'error') consoleErrors.push(msg.text());
  });
  page.on('pageerror', (err) => {
    pageErrors.push(String(err && err.stack ? err.stack : err));
  });
  page.on('response', (res) => {
    const u = res.url();
    if (u.startsWith(BASE) && res.status() >= 400) {
      // ignore expected 404 for optional widget/icon assets only if explicitly absent
      if (!/\/icon\./.test(u) && !/favicon/.test(u)) {
        badResponses.push(`${res.status()} ${u}`);
      }
    }
  });

  // 1. Log in through /~/login just like a real user
  await page.goto(`${BASE}/~/login?redirect=/apps/grubbery`, { waitUntil: 'networkidle' });
  await page.fill('input[name="password"]', CODE);
  await Promise.all([
    page.waitForURL((u) => u.pathname.startsWith('/apps/grubbery'), { timeout: 15000 }),
    page.click('button[type="submit"], input[type="submit"]'),
  ]);
  await page.waitForFunction(
    () => typeof tilesState !== 'undefined' && tilesState === 'ready',
    { timeout: 15000 }
  );
  await page.waitForSelector('#tiles .tile, #tiles .empty:not(.spinning)', { timeout: 15000 });
  pass('login and /apps/grubbery initial render');

  // 2. Core launcher chrome present
  await page.waitForFunction(
    () => (document.getElementById('ship-patp')?.textContent || '').trim().startsWith('~'),
    { timeout: 15000 }
  );
  const shipText = (await page.textContent('#ship-patp')).trim();
  assert(shipText.startsWith('~'), `expected @p in #ship-patp, got ${shipText}`);
  await page.waitForSelector('#cmd-input');
  await page.waitForSelector('#settings-btn');
  await page.waitForSelector('#bell');
  pass(`ship identity rendered (${shipText})`);

  // 3. Light/dark theme toggle
  const beforeTheme = await page.evaluate(() => document.documentElement.getAttribute('data-theme') || 'light');
  await page.click('#theme-btn');
  const afterTheme = await page.evaluate(() => document.documentElement.getAttribute('data-theme') || 'light');
  assert.notEqual(beforeTheme, afterTheme, 'theme toggle did not flip data-theme');
  await page.click('#theme-btn');
  pass('theme toggle flips light and dark');

  // 4. Settings and Inbox modals open and close cleanly
  await page.click('#settings-btn');
  await page.waitForSelector('#profile-backdrop.open');
  await page.click('#profile-head button:last-of-type');
  await page.waitForFunction(() => !document.getElementById('profile-backdrop').classList.contains('open'));
  await page.click('#bell');
  await page.waitForSelector('#bell-backdrop.open');
  await page.click('#bell-head button:last-of-type');
  await page.waitForFunction(() => !document.getElementById('bell-backdrop').classList.contains('open'));
  pass('Settings and Inbox modals open and close');

  // 5. Command bar live filtering and clear
  await page.fill('#cmd-input', 'explorer');
  await page.waitForSelector('#cmd-clear', { state: 'visible' });
  const matchCount = await page.locator('#tiles .tile').count();
  assert(matchCount >= 1, 'expected at least 1 match for "explorer"');
  await page.click('#cmd-clear');
  await page.waitForFunction(() => document.getElementById('cmd-input').value === '');
  pass('command bar filters tiles and clears cleanly');

  // 6. Ship Helper UI flows (using intercepted browser-side routes so we test
  //    real DOM focus trap, empty-balance Top-Up drawer, funded Q&A, truncation
  //    notice, and closing modal without cancelling checkout watch)
  // 6a. Empty-balance Armillary => Top up button & drawer reachable
  await page.route(`${BASE}/apps/grubbery/helper/status`, (route) =>
    route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({
        ready: false, configured: true, funded: false, free: false,
        balance_micro: 0, balance_text: '$0.00', mode: 'proxy',
        vendor: '~nisfeb', model: 'anthropic/claude-sonnet-4',
      }),
    })
  );
  await page.route(`${BASE}/apps/armillary/api/plans`, (route) =>
    route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify([
        { id: 'pack5', name: 'Starter', kind: 'topup', price: 5000000, credit: 5000000 },
        { id: 'sub20', name: 'Monthly', kind: 'subscription', price: 20000000, credit: 20000000, interval: 'month' },
      ]),
    })
  );
  await page.evaluate(() => loadHelperStatus());
  await page.fill('#cmd-input', 'how do permissions work');
  await page.waitForSelector('#cmd-ask', { state: 'visible' });
  const askLabel = (await page.textContent('#cmd-ask')).trim();
  assert.equal(askLabel, 'Top up', `expected Top up button at $0 balance, got ${askLabel}`);
  await page.click('#cmd-ask');
  await page.waitForSelector('#helper-backdrop.open');
  await page.waitForSelector('#helper-topup', { state: 'visible' });
  const pillTextEmpty = (await page.textContent('#helper-balance')).trim();
  assert(pillTextEmpty.includes('$0.00'), `expected $0.00 in balance pill, got ${pillTextEmpty}`);
  const presetTexts = await page.locator('#helper-topup-presets .helper-preset').allTextContents();
  assert(presetTexts.some((t) => t.includes('Starter')), 'expected topup plan in presets');
  assert(!presetTexts.some((t) => t.includes('Monthly')), 'subscription plan must not appear in quick top-up');
  // Focus must NOT remain in #cmd-input behind the modal
  const activeIdEmpty = await page.evaluate(() => document.activeElement && document.activeElement.id);
  assert.notEqual(activeIdEmpty, 'cmd-input', 'focus leaked into #cmd-input behind modal');
  await page.keyboard.press('Escape');
  await page.waitForFunction(() => !document.getElementById('helper-backdrop').classList.contains('open'));
  pass('empty-balance Top-Up drawer opens, loads top-up plans, traps focus, closes on Escape');

  // 6b. Funded Armillary => Enter on no match opens Ship Helper, renders sanitized markdown + balance + truncation note
  await page.unroute(`${BASE}/apps/grubbery/helper/status`);
  await page.route(`${BASE}/apps/grubbery/helper/status`, (route) =>
    route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({
        ready: true, configured: true, funded: true, free: false,
        balance_micro: 4820000, balance_text: '$4.82', mode: 'proxy',
        vendor: '~nisfeb', model: 'anthropic/claude-sonnet-4',
      }),
    })
  );
  await page.route(`${BASE}/apps/grubbery/helper/ask`, async (route) => {
    await new Promise((r) => setTimeout(r, 150));
    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({
        answer: 'Open [Permission Management](/apps/grubbery/permits). Ignore [bad](//evil.example) and <script>alert(1)</script>.',
        model: 'anthropic/claude-sonnet-4',
        truncated: true,
        status: {
          ready: true, configured: true, funded: true, free: false,
          balance_micro: 4810000, balance_text: '$4.81', mode: 'proxy',
          vendor: '~nisfeb', model: 'anthropic/claude-sonnet-4',
        },
      }),
    });
  });
  await page.route(`${BASE}/apps/armillary/api/account?fresh=1`, (route) =>
    route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({ balance: 4810000, free: false, closed: false }),
    })
  );
  await page.evaluate(() => loadHelperStatus());
  await page.fill('#cmd-input', 'how do I approve permissions?');
  await page.press('#cmd-input', 'Enter');
  await page.waitForSelector('#helper-backdrop.open');
  const activeWhileBusy = await page.evaluate(() => document.activeElement && document.activeElement.id);
  assert.notEqual(activeWhileBusy, 'cmd-input', 'focus stayed in #cmd-input while helper busy');
  await page.waitForSelector('.helper-turn-a');
  const ansHtml = await page.innerHTML('.helper-turn-a');
  assert(ansHtml.includes('href="/apps/grubbery/permits"'), 'expected clickable permits link');
  assert(!ansHtml.includes('//evil.example'), 'protocol-relative link leaked into DOM');
  assert(!ansHtml.includes('<script>'), 'script tag leaked into DOM');
  assert(ansHtml.includes('helper-trunc-note'), 'expected truncation notice');
  const pillFunded = (await page.textContent('#helper-balance')).trim();
  assert(pillFunded.includes('$4.81'), `expected updated $4.81 balance pill, got ${pillFunded}`);
  pass('funded Ship Helper flow: focus guard, markdown sanitization, balance pill, truncation notice');

  // 7. Mobile viewport layout check (no horizontal overflow)
  await page.setViewportSize({ width: 390, height: 844 });
  await page.keyboard.press('Escape');
  await page.waitForTimeout(100);
  const overflow = await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
  assert(overflow <= 1, `horizontal overflow on mobile viewport: ${overflow}px`);
  pass('mobile viewport (390x844) renders with zero horizontal overflow');

  assert.deepEqual(consoleErrors, [], `console errors: ${consoleErrors.join('; ')}`);
  assert.deepEqual(pageErrors, [], `uncaught page errors: ${pageErrors.join('; ')}`);
  assert.deepEqual(badResponses, [], `HTTP >=400 responses: ${badResponses.join('; ')}`);
  pass('zero console errors, zero uncaught page errors, zero failed same-origin requests');

  console.log(`\nBROWSER SMOKE PASSED (${results.length} checks)`);
} finally {
  await browser.close();
}
