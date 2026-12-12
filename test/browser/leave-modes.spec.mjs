import { test, expect } from '@playwright/test'
import { readFile } from 'node:fs/promises'

async function open(page, path) {
  await page.goto(path, { waitUntil: 'domcontentloaded' })
  await expect(page.locator('html')).toHaveAttribute('data-free-ready','true')
}

test('a 2028 bridge survives the trip to the planner and keeps its dates in ICS', async ({ page }) => {
  await open(page, '/podaljsani-vikendi/2028/')
  const plan = page.locator('.break-choice').nth(1)
  await expect(plan).toContainText('28. aprila')
  await expect(plan.locator('.break-choice-total strong')).toHaveText('6')
  await plan.locator('.break-open').click()
  await expect(page.locator('#vacation-type')).toHaveValue('single')
  await expect(page.locator('[data-vacation-total]')).toHaveText('6')
  await expect(page.locator('.vacation-request')).toContainText(/28\.\s*4\./)
  await expect(page.locator('[data-vacation-spent]')).toHaveText('1 / 1')
  const file = page.waitForEvent('download')
  await page.locator('[data-vacation-export]').click()
  const contents = await readFile(await (await file).path(), 'utf8')
  expect(contents.match(/BEGIN:VEVENT/g)).toHaveLength(1)
  expect(contents).toContain('DTSTART;VALUE=DATE:20280427')
  expect(contents).toContain('DTEND;VALUE=DATE:20280503')
  expect(contents.replace(/\r\n /g,'')).toMatch(/DESCRIPTION:.*28\.\s*april/)
})

test('single and split plans, removal and a shared shorter selection', async ({ page }) => {
  await open(page, '/nacrtovalnik-dopusta/?year=2027&budget=4&mode=single&from=2027-04-24&to=2027-04-27')
  await expect(page.locator('[data-vacation-total]')).toHaveText('4')
  await expect(page.locator('[data-vacation-spent]')).toHaveText('1 / 4')
  await page.locator('[data-vacation-reset]').click()
  await expect(page.locator('[data-vacation-total]')).toHaveText('9')
  await page.locator('#vacation-type').selectOption('multi')
  await expect.poll(() => page.locator('.vacation-plan-item').count()).toBeGreaterThan(1)
  await page.locator('#vacation-type').selectOption('single')
  await page.locator('.vacation-remove-period').click()
  await expect(page.locator('[data-vacation-export]')).toBeDisabled()
  await page.locator('[data-toggle-plan]').nth(1).click()
  await expect(page.locator('.vacation-plan-item')).toHaveCount(1)
  const key = await page.locator('[data-remove-plan]').getAttribute('data-remove-plan')
  await open(page, page.url())
  await expect(page.locator('[data-remove-plan]')).toHaveAttribute('data-remove-plan', key)
  await expect(page.locator('[data-vacation-export]')).toBeEnabled()
})

test('the four archive-only working holidays are included, Triglav starts in 2027', async ({page}) => {
  await open(page, '/prazniki/2026/')
  await expect(page.locator('main tbody tr')).toHaveCount(22)
  await expect(page.locator('#working-2026 tbody tr')).toHaveCount(7)
  await expect(page.locator('#working-2026 tbody')).not.toContainText('dan Triglava')
  for(const slug of ['dan-primoza-trubarja','zdruzitev-prekmurskih-slovencev','vrnitev-primorske','dan-slovenskega-sporta']){
    await expect(page.locator(`#working-2026 tbody a[href="/prazniki/${slug}/"]`)).toHaveCount(1)
  }
})

test('quarter choices open precisely the requested break', async ({ page }) => {
  await open(page, '/podaljsani-vikendi/2030/')
  const block = page.locator('[data-fieldwork="breaks"]')
  await block.locator('select').selectOption({index: 2})
  await expect(block.locator('.planning-next')).toHaveAttribute('href',/year=2030.*from=2030-0[789]-/)
  const link = new URL(await block.locator('.planning-next').getAttribute('href'),page.url())
  await block.locator('.planning-next').click()
  await expect(page.locator('[data-remove-plan]')).toHaveAttribute('data-remove-plan',link.searchParams.get('from')+'/'+link.searchParams.get('to'))
})
