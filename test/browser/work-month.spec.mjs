import { test, expect } from '@playwright/test';
import { readFile } from 'node:fs/promises';

test('four-day week carries to leap February, its day-by-day CSV and range calculator', async ({page}) => {
  await page.goto('/delovni-dnevi/2028/');
  await expect(page.locator('html')).toHaveAttribute('data-free-ready', 'true');
  await page.locator('[data-workdays-hours]').fill('7.5');
  await page.locator('.workdays-weekdays input[value="5"]').uncheck({force:true});
  const month = page.locator('[data-workdays-card][data-month="2"]');
  await expect(month.locator('[data-month-days]')).toHaveText('16');
  await expect(month.locator('[data-month-hours]')).toHaveText('120');
  await month.click();
  await expect(page.locator('[data-period-count]')).toHaveText('16 delovnih dni');
  await expect(page.locator('[data-period-hours]')).toHaveText('120 ur');
  await expect(page.locator('[data-period-excluded]')).toContainText('8.2.');
  await expect(page.locator('[data-work-month] a[rel=next]')).toHaveAttribute('href',/marec\/\?.*hours=7.5/);
  const file = page.waitForEvent('download');
  await page.locator('[data-period-save]').click();
  const csv = await readFile(await (await file).path(), 'utf8');
  const entries = csv.trim().split(/\r?\n/).slice(1).map(line => line.split(';'));
  expect(entries).toHaveLength(29);
  expect(entries[7]).toEqual(['2028-02-08','torek','2028-W06','Dela prost dan po zakonu','0']);
  expect(entries.at(-1)).toEqual(['2028-02-29','torek','2028-W09','Delovni dan','7,5']);
  expect(entries.reduce((sum, row) => sum + Number(row.at(-1).replace(',','.')),0)).toBe(120);
  await page.locator('[data-period-calculator]').click();
  await expect(page.locator('[data-wdc-primary]')).toHaveText('16',{timeout:25000});
  await expect(page.locator('[data-wdc-stat="hours"]')).toHaveText('120 ur');
});

test('month ignores malformed settings, prevents invalid exports and restores the standard week', async ({page}) => {
  await page.goto('/delovni-dnevi/2027/januar/?weekdays=9&hours=32&holidays=bad');
  const box = page.locator('[data-work-month]');
  await expect(box.locator('[data-period-count]')).toHaveText('20 delovnih dni');
  await box.locator('summary').click();
  await box.locator('[data-period-skip]').uncheck();
  await expect(box.locator('[data-period-count]')).toHaveText('21 delovnih dni');
  await box.locator('[data-period-daily]').fill('');
  await expect(box.locator('[data-period-save]')).toBeDisabled();
  await expect(box.locator('#period-error')).toBeVisible();
  await box.locator('[data-period-reset]').click();
  await expect(box.locator('[data-period-hours]')).toHaveText('160 ur');
  await expect(box.locator('[data-period-save]')).toBeEnabled();
  await expect(box.locator('a[rel=prev]')).toHaveCount(0);
});
