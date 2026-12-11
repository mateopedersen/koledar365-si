import { test, expect } from '@playwright/test'

test('Ljubljana dates govern the next day off even with another month open', async ({page}) => {
  await page.clock.setFixedTime(new Date('2027-08-16T22:15:00Z'))
  await page.goto('/?year=2028&month=2')
  await expect(page.locator('html')).toHaveAttribute('data-free-ready','true')
  const assertDay = async (today, expected, countdown) => {
    await expect(page.locator('[data-local-today]')).toHaveAttribute('datetime', today)
    await expect(page.locator('.home-header-spotlight time')).toHaveAttribute('datetime', expected)
    await expect(page.locator('.holiday-feature__date time')).toHaveAttribute('datetime', expected)
    await expect(page.locator('.home-header-spotlight small')).toHaveText(countdown)
    await expect(page.locator('.workspace')).toHaveAttribute('data-home-month','2')
  }
  await assertDay('2027-08-17','2027-10-31','Še 75 dni')
  await expect(page.locator('.left-panel .upcoming time').first()).toHaveAttribute('datetime','2027-08-17')
  for(const [utc,day,holiday,description] of [
    ['2027-10-28T22:05:00Z','2027-10-29','2027-10-31','Še 2 dneva'],
    ['2027-10-31T01:05:00Z','2027-10-31','2027-10-31','Danes'],
    ['2027-12-31T18:00:00Z','2027-12-31','2028-01-01','Še 1 dan'],
  ]) {
    await page.clock.setFixedTime(new Date(utc))
    await page.evaluate(() => document.dispatchEvent(new Event('visibilitychange')))
    await assertDay(day,holiday,description)
  }
})
