import { test, expect } from '@playwright/test';

const noticeKey = 'koledar365:cookie-preferences:v1';

test('cookie consent appears without advertising before the main script loads', async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.addInitScript(key => {
    if (sessionStorage.getItem('notice-test-reset') === 'done') return;
    localStorage.removeItem(key);
    localStorage.removeItem('k365.consent');
    localStorage.removeItem('k365.analytics-consent');
    sessionStorage.setItem('notice-test-reset', 'done');
  }, noticeKey);

  let release;
  const applicationMayLoad = new Promise(resolve => { release = resolve; });
  await page.route('**/assets/application-*.js', async route => {
    await applicationMayLoad;
    await route.continue();
  });

  try {
    const response = await page.goto('/prazniki/2027/', { waitUntil: 'commit' });
    expect(response?.ok()).toBe(true);
    const notice = page.locator('#storage-notice');
    await expect(notice).toBeVisible();
    await expect(notice.getByRole('link', { name: 'Politika piškotkov' })).toHaveAttribute('href', '/piskotki/');
    await expect(notice.locator('button')).toHaveCount(4);
    await expect(notice.getByRole('button', { name: 'Dovoli analitiko', exact: true })).toBeVisible();
    await expect(page.locator('[data-advertising-stage], [data-sponsored-link]')).toHaveCount(0);

    const layout = await notice.evaluate(bar => {
      const rect = bar.getBoundingClientRect();
      return { left: rect.left, right: rect.right, bottom: rect.bottom, height: rect.height, viewport: document.documentElement.clientWidth };
    });
    expect(layout.left).toBe(0);
    expect(layout.right).toBe(layout.viewport);
    expect(layout.bottom).toBe(844);
    expect(layout.height).toBeLessThanOrEqual(240);
    for (const button of await notice.getByRole('button').all()) {
      expect((await button.boundingBox()).height).toBeGreaterThanOrEqual(44);
    }

    await notice.getByRole('button', { name: 'Brez analitike', exact: true }).click();
    await expect(notice).toBeHidden();
    expect(await page.evaluate(() => localStorage.getItem('k365.consent'))).toBeNull();
    expect(await page.evaluate(() => JSON.parse(localStorage.getItem('k365.analytics-consent')).allowed)).toBe(false);
    const acknowledgement = await page.evaluate(key => JSON.parse(localStorage.getItem(key)), noticeKey);
    expect(acknowledgement.expiresAt - acknowledgement.savedAt).toBe(180 * 86400000);
  } finally {
    release();
  }

  await page.reload();
  await expect(page.locator('#storage-notice')).toBeHidden();
  await expect(page.locator('script[src*="bauval"], iframe[src*="bauval"], script[src*="googletagmanager"]')).toHaveCount(0);
});

test('closing this page and allowing the city are separate actions', async ({ page }) => {
  await page.addInitScript(key => {
    localStorage.removeItem(key);
    localStorage.removeItem('k365.analytics-consent');
  }, noticeKey);
  await page.goto('/piskotki/');
  const notice = page.locator('#storage-notice');
  await expect(notice).toBeVisible();
  await notice.getByRole('button', { name: 'Zapri obvestilo na tej strani' }).click();
  await expect(notice).toBeHidden();
  expect(await page.evaluate(key => localStorage.getItem(key), noticeKey)).toBeNull();
  expect(await page.evaluate(() => localStorage.getItem('k365.analytics-consent'))).toBeNull();
  await page.reload();
  await expect(notice).toBeVisible();
  await notice.getByRole('button', { name: 'Zapri obvestilo na tej strani' }).click();

  const opener = page.locator('main [data-cookie-open]').first();
  const dialog = page.getByRole('dialog', { name: 'Nastavitve zasebnosti' });
  await opener.click();
  const checkbox = dialog.getByRole('checkbox', { name: 'Zapomni si izbrano mesto' });
  await expect(dialog.getByRole('checkbox')).toHaveCount(2);
  await expect(checkbox).not.toBeChecked();
  await expect(dialog.getByRole('checkbox', { name: 'Dovoli analitiko obiskov' })).not.toBeChecked();
  await checkbox.check();
  await dialog.getByRole('button', { name: 'Shrani nastavitve' }).click();
  await expect(dialog).toBeHidden();
  await expect(opener).toBeFocused();
  expect(await page.evaluate(() => JSON.parse(localStorage.getItem('k365.consent')).preferences)).toBe(true);
  expect(await page.evaluate(() => JSON.parse(localStorage.getItem('k365.analytics-consent')).allowed)).toBe(false);

  await page.evaluate(() => {
    localStorage.setItem('k365.city', JSON.stringify('maribor'));
    localStorage.setItem('k365.personal.v1', JSON.stringify({ events: [], notes: { test: 'hranimo' } }));
  });
  await opener.click();
  await expect(checkbox).toBeChecked();
  await checkbox.uncheck();
  await dialog.getByRole('button', { name: 'Shrani nastavitve' }).click();
  await expect(dialog).toBeHidden();
  expect(await page.evaluate(() => localStorage.getItem('k365.city'))).toBeNull();
  expect(await page.evaluate(() => JSON.parse(localStorage.getItem('k365.personal.v1')).notes.test)).toBe('hranimo');
});


test('analytics consent loads the Google tag through the production security policy', async ({ page }) => {
  await page.addInitScript(() => localStorage.removeItem('k365.analytics-consent'));
  const violations = [];
  await page.exposeFunction('recordAnalyticsCspViolation', uri => violations.push(uri));
  await page.addInitScript(() => document.addEventListener('securitypolicyviolation', event => {
    if (/google(?:tagmanager|-[a-z]+)?\.com/.test(event.blockedURI)) window.recordAnalyticsCspViolation(event.blockedURI);
  }));
  await page.route('https://www.googletagmanager.com/gtag/js?*', route => route.fulfill({
    contentType: 'application/javascript', body: 'window.k365GoogleTagLoaded = true;',
  }));
  await page.goto('/piskotki/');
  expect(await page.evaluate(() => window.k365GoogleTagLoaded)).toBeUndefined();
  await page.locator('main [data-cookie-open]').first().click();
  const dialog = page.getByRole('dialog', { name: 'Nastavitve zasebnosti' });
  await dialog.getByRole('checkbox', { name: 'Dovoli analitiko obiskov' }).check();
  await dialog.getByRole('button', { name: 'Shrani nastavitve' }).click();
  await expect.poll(() => page.evaluate(() => window.k365GoogleTagLoaded)).toBe(true);
  expect(violations).toEqual([]);
});

test('one explicit choice starts one page view and leaves city settings alone', async ({ page }) => {
  await page.addInitScript(key => {
    if (sessionStorage.getItem('quick-choice-setup')) return;
    sessionStorage.setItem('quick-choice-setup', 'done');
    localStorage.removeItem(key);
    localStorage.removeItem('k365.consent');
    localStorage.setItem('k365.personal.v1', JSON.stringify({ notes: { test: 'ostane' } }));
  }, noticeKey);
  let loads = 0;
  await page.route('https://www.googletagmanager.com/gtag/js?*', route => {
    loads += 1;
    return route.fulfill({ contentType: 'application/javascript', body: 'window.k365GoogleTagLoaded = true;' });
  });
  const pageviews = () => page.evaluate(() => (window.dataLayer || []).filter(entry =>
    (entry[0] === 'config' && entry[2].send_page_view) || (entry[0] === 'event' && entry[1] === 'page_view')
  ).map(entry => entry[2].page_location));
  await page.goto('/piskotki/?filter=private#info');
  const notice = page.locator('#storage-notice');
  await expect(notice).toBeVisible();
  expect(loads).toBe(0);
  await notice.getByRole('button', { name: 'Dovoli analitiko', exact: true }).click();
  await expect(notice).toBeHidden();
  await expect.poll(() => page.evaluate(() => window.k365GoogleTagLoaded)).toBe(true);
  expect(await pageviews()).toEqual([new URL(page.url()).origin + '/piskotki/']);
  expect(await page.evaluate(() => localStorage.getItem('k365.consent'))).toBeNull();
  expect(await page.evaluate(() => JSON.parse(localStorage.getItem('k365.analytics-consent')).allowed)).toBe(true);

  const edit = page.locator('main [data-cookie-open]').first();
  const dialog = page.getByRole('dialog', { name: 'Nastavitve zasebnosti' });
  const choice = dialog.getByRole('checkbox', { name: 'Dovoli analitiko obiskov' });
  const save = dialog.getByRole('button', { name: 'Shrani nastavitve' });
  await edit.click();
  await expect(choice).toBeChecked();
  await save.click();
  expect(await pageviews()).toHaveLength(1);
  await page.reload();
  await expect(notice).toBeHidden();
  await expect.poll(() => page.evaluate(() => window.k365GoogleTagLoaded)).toBe(true);
  expect(await pageviews()).toHaveLength(1);
  await edit.click();
  await choice.uncheck();
  await save.click();
  expect(await page.evaluate(() => window['ga-disable-' + document.querySelector('#cookie-preferences-runtime').dataset.ga4MeasurementId])).toBe(true);
  expect(await pageviews()).toHaveLength(1);
  await page.reload();
  await expect(notice).toBeHidden();
  expect(await pageviews()).toHaveLength(0);
  expect(loads).toBe(2);
  expect(await page.evaluate(() => JSON.parse(localStorage.getItem('k365.personal.v1')).notes.test)).toBe('ostane');
});

test('blocked storage keeps analytics off and does not break the notice', async ({ page }) => {
  await page.addInitScript(() => {
    const blocked = () => { throw new DOMException('Storage unavailable', 'SecurityError'); };
    Object.defineProperty(window, 'localStorage', { get: blocked });
    Object.defineProperty(document, 'cookie', { get: blocked, set: blocked });
  });
  let attempts = 0;
  await page.route('https://www.googletagmanager.com/**', route => {
    attempts += 1;
    return route.abort();
  });
  await page.goto('/piskotki/');
  const notice = page.locator('#storage-notice');
  await notice.getByRole('button', { name: 'Dovoli analitiko', exact: true }).click();
  const dialog = page.getByRole('dialog', { name: 'Nastavitve zasebnosti' });
  await expect(dialog.getByRole('status')).toContainText('Analitika ostaja izklopljena.');
  await expect(dialog.getByRole('checkbox', { name: 'Dovoli analitiko obiskov' })).not.toBeChecked();
  await dialog.getByRole('button', { name: 'Prekliči' }).click();
  await notice.getByRole('button', { name: 'Zapri obvestilo na tej strani' }).click();
  await expect(notice).toBeHidden();
  expect(attempts).toBe(0);
});
