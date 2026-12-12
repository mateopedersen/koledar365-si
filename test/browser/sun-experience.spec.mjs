import {test,expect} from '@playwright/test';

import {chooseNecessaryCookies} from './cookie-helpers.mjs';

test('sunrise pages cover all official Slovenian cities and respond to city, date and time',async({page})=>{
 await page.goto('/soncni-vzhod-in-zahod/?city=maribor&date=2027-07-15');
 await chooseNecessaryCookies(page);
 await expect(page.locator('[data-sun-city] option')).toHaveCount(69);
 await expect(page.locator('[data-sun-city]')).toHaveValue('maribor');
 await expect(page.locator('[data-sun-date]')).toHaveValue('2027-07-15');
 await expect(page.locator('[data-sun-heading]')).toContainText('Maribor');
 await expect(page.locator('[data-sun-value="sunrise"]')).not.toHaveText('—');
 await expect(page.locator('[data-sun-value="sunset"]')).not.toHaveText('—');
 await expect(page.locator('[data-sun-path]')).toHaveAttribute('d',/^M/);
 await page.locator('[data-sun-city]').selectOption('koper');
 await expect(page).toHaveURL(/soncni-vzhod-in-zahod\/koper\/\?date=2027-07-15/);
 await expect(page.locator('[data-sun-heading]')).toContainText('Koper');
 await expect(page.locator('[data-sun-coordinate-source]')).toHaveAttribute('href', 'https://en.wikipedia.org/wiki/Koper');
 await expect(page.locator('[data-sun-coordinate-source]')).toHaveText('Koordinate: Koper');
 await expect(page.locator('[data-sun-time]')).toBeEnabled();
 await expect(page.locator('[data-sun-date]')).toHaveValue('2027-07-15');
 await page.locator('[data-sun-time]').evaluate((slider)=>{slider.value='60';slider.dispatchEvent(new Event('input',{bubbles:true}))});
 await expect(page.locator('[data-sun-position]')).toContainText('pod obzorjem');
 const before=await page.locator('[data-sun-object]').getAttribute('transform');
 await page.locator('[data-sun-play]').click();
 await expect(page.locator('[data-sun-play]')).toHaveAttribute('aria-pressed','true');
 await page.waitForTimeout(450);
 await expect.poll(()=>page.locator('[data-sun-object]').getAttribute('transform')).not.toBe(before);
 await page.locator('[data-sun-play]').click();
 await expect(page.locator('[data-sun-play]')).toHaveAttribute('aria-pressed','false');
});

test('the city list is searchable without accents and the layout fits a phone',async({page})=>{
 await page.setViewportSize({width:390,height:844});
 await page.goto('/soncni-vzhod-in-zahod/');
 await chooseNecessaryCookies(page);
 const filter=page.locator('[data-sun-city-filter]');
 await filter.fill('crnomelj');
 await expect(page.locator('.sun-city-link:visible')).toHaveCount(1);
 await expect(page.locator('.sun-city-link:visible')).toContainText('Črnomelj');
 await expect(page.locator('[data-sun-city-count]')).toHaveText('1 mesto');
 const widths=await page.evaluate(()=>({inner:innerWidth,body:document.body.scrollWidth,scene:document.querySelector('[data-sun-scene]').getBoundingClientRect().width}));
 expect(widths.body).toBeLessThanOrEqual(widths.inner);
 expect(widths.scene).toBeLessThan(widths.inner);
 expect(await page.locator('.sun-city-grid').evaluate((grid)=>getComputedStyle(grid).gridTemplateColumns.split(' ').length)).toBe(1);
});

test('all 69 city cards show their own lazy photo and linked photo credits',async({page})=>{
 await page.goto('/soncni-vzhod-in-zahod/');
 const result=await page.locator('.sun-city-link').evaluateAll(async(cards)=>{
  return cards.map((card)=>({
   id:card.querySelector('.sun-city-link__main')?.getAttribute('href').split('/').filter(Boolean).at(-1),
   name:card.querySelector('.sun-city-link__copy strong')?.textContent.trim(),
   title:card.querySelector('.sun-city-link__mark')?.getAttribute('alt'),
   image:card.querySelector('.sun-city-link__mark')?.getAttribute('src'),
   loading:card.querySelector('.sun-city-link__mark')?.getAttribute('loading'),
   credit:card.querySelector('.sun-city-link__credit')?.getAttribute('href'),
   text:card.querySelector('.sun-city-link__credit')?.textContent.trim()
  }));
 });
 expect(result).toHaveLength(69);
 expect(new Set(result.map((city)=>city.image)).size).toBe(69);
 expect(result.every((city)=>city.image?.startsWith(`/city-marks/${city.id}.`)&&city.title===`${city.name} na fotografiji`&&city.loading==='lazy'&&city.credit===`/fotografije-in-licence/#${city.id}`&&city.text.length>8)).toBe(true);
 for (const width of [320, 768, 1024, 1440]) {
  await page.setViewportSize({ width, height: 900 });
  const clipped = await page.locator('.sun-city-link__copy strong, .sun-city-link__credit span').evaluateAll(labels => labels.filter(label => {
   const style = getComputedStyle(label);
   const range = document.createRange();
   range.selectNodeContents(label);
   return style.textOverflow === 'ellipsis' || range.getBoundingClientRect().right > label.getBoundingClientRect().right + 1;
  }).map(label => label.textContent.trim()));
  expect(clipped, width + 'px').toEqual([]);
 }
 const firstMain=page.locator('.sun-city-link__main').first();
 await firstMain.focus();
 await expect(firstMain).toBeFocused();
 const firstCredit=page.locator('.sun-city-link__credit').first();
 await page.keyboard.press('Tab');
 await expect(firstCredit).toBeFocused();
 await expect(firstCredit).toHaveCSS('outline-style','solid');
});

test('the mobile privacy choice stays a compact, usable bottom ribbon',async({page})=>{
 await page.setViewportSize({width:390,height:844});
 await page.addInitScript(()=>localStorage.removeItem('koledar365:cookie-preferences:v1'));
 await page.goto('/soncni-vzhod-in-zahod/');
 const banner=page.locator('#storage-notice');
 await expect(banner).toBeVisible();
 const layout=await page.evaluate(()=>{
  const bar=document.querySelector('#storage-notice').getBoundingClientRect();
  const choices=[...document.querySelectorAll('#storage-notice :is(button, a)')].map(button=>{
   const box=button.getBoundingClientRect();
   return{visible:box.width>0&&box.height>0,inside:box.top>=bar.top&&box.bottom<=bar.bottom+1};
  });
  const settings=document.querySelector('#storage-notice [data-cookie-open]')?.getBoundingClientRect();
  return{height:bar.height,choices,settingsVisible:Boolean(settings?.width&&settings?.height)};
 });
 expect(layout.height).toBeLessThanOrEqual(225);
 expect(layout.choices).toHaveLength(4);
 expect(layout.settingsVisible).toBe(true);
 expect(layout.choices.every(choice=>choice.visible&&choice.inside)).toBe(true);
 await chooseNecessaryCookies(page);
 await expect(banner).toBeHidden();
});

test('the sky, Sun visibility, and moving clouds follow the real solar altitude',async({page})=>{
 await page.goto('/soncni-vzhod-in-zahod/?city=ljubljana&date=2027-07-15');
 const scene=page.locator('[data-sun-scene]');
 const sun=page.locator('[data-sun-object]');
 const clouds=page.locator('[data-sun-cloud="upper"]');
 const skyStops=scene.locator('#sun-sky stop');
 const setMinute=async(minute)=>page.locator('[data-sun-time]').evaluate((slider,value)=>{slider.value=String(value);slider.dispatchEvent(new Event('input',{bubbles:true}))},minute);
 const noonTransform=await clouds.getAttribute('transform');
 await setMinute(60);
 await expect(scene).toHaveAttribute('data-sun-phase','night');
 await expect(sun).toHaveCSS('opacity','0');
 const nightColors=await skyStops.evaluateAll(stops=>stops.map(stop=>stop.getAttribute('stop-color')));
 const cloudAtNight=await clouds.getAttribute('transform');
 await setMinute(720);
 await expect(scene).toHaveAttribute('data-sun-phase','day');
 await expect(sun).toHaveCSS('opacity','1');
 await expect(page.locator('[data-sun-position]')).toContainText('azimut');
 const dayColors=await skyStops.evaluateAll(stops=>stops.map(stop=>stop.getAttribute('stop-color')));
 expect(dayColors).not.toEqual(nightColors);
 expect(cloudAtNight).not.toBe(noonTransform);
 await expect(page.locator('[data-sun-reflection]')).toHaveAttribute('d',/^M/);
});

test('the animated solar disc shows observed surface detail and warm horizon light',async({page})=>{
 await page.goto('/soncni-vzhod-in-zahod/?city=ljubljana&date=2027-07-15');
 const scene=page.locator('[data-sun-scene]');
 await expect(scene.locator('[data-sun-disc-photo]')).toHaveAttribute('href','/images/solar/sdo-hmiic-photosphere-2026-10-21.jpg');
 await expect(scene.locator('#sun-surface-detail feTurbulence')).toHaveAttribute('baseFrequency','.72');
 await page.locator('[data-sun-time]').evaluate((slider)=>{slider.value='360';slider.dispatchEvent(new Event('input',{bubbles:true}))});
 const sepia=await page.locator('[data-sun-object]').evaluate((sun)=>Number(sun.style.filter.match(/sepia\(([\d.]+)/)?.[1]||0));
 const warmCloud=await scene.locator('[data-cloud-warm]').first().evaluate((cloud)=>Number(cloud.style.opacity));
 expect(sepia).toBeGreaterThan(0);
 expect(warmCloud).toBeGreaterThan(0);
 await expect(scene.locator('[data-sun-scatter]')).toHaveAttribute('rx',/^[1-9]/);
});

test('the nearest-city button uses the approved browser position locally',async({page,context})=>{
 await context.grantPermissions(['geolocation']);
 await context.setGeolocation({latitude:46.0511,longitude:14.5051});
 await page.goto('/soncni-vzhod-in-zahod/');
 await chooseNecessaryCookies(page);
 await page.locator('[data-sun-locate]').click();
 await expect(page.locator('[data-sun-city]')).toHaveValue('ljubljana');
 await expect(page.locator('[data-sun-status]')).toContainText('Vaših koordinat ne pošiljamo');
});

test('default solar date follows Ljubljana today after a static build and history navigation', async ({page}) => {
 await page.clock.setFixedTime(new Date('2028-02-29T23:30:00Z'));
 await page.goto('/soncni-vzhod-in-zahod/koper/');
 await chooseNecessaryCookies(page);
 await expect(page.locator('[data-sun-date]')).toHaveValue('2028-03-01');
 await page.locator('[data-sun-date]').fill('2027-07-15');
 await page.locator('[data-sun-date]').press('Tab');
 await expect(page).toHaveURL(/date=2027-07-15/);
 await page.goBack();
 await expect(page.locator('[data-sun-date]')).toHaveValue('2028-03-01');
 await page.goto('/soncni-vzhod-in-zahod/koper/?date=2028-02-29');
 await expect(page.locator('[data-sun-date]')).toHaveValue('2028-02-29');
 await page.goto('/soncni-vzhod-in-zahod/koper/?date=2027-02-30');
 await expect(page.locator('[data-sun-date]')).toHaveValue('2028-03-01');
 await expect(page.locator('[data-sun-value="sunrise"]')).not.toHaveText('—');
 await expect(page.locator('[data-sun-status]')).toContainText('Datum v povezavi ni veljaven');
});

test('the city guide and its comparison links follow the selected city and date', async ({page}) => {
 await page.goto('/soncni-vzhod-in-zahod/ljubljana/?date=2027-09-22');
 await chooseNecessaryCookies(page);
 await page.locator('[data-sun-city]').selectOption('koper');
 await expect(page).toHaveURL(/\/koper\/\?date=2027-09-22#izracun/);
 await expect(page.locator('main h1')).toContainText('Koper');
 await expect(page.locator('.planning-copy h2')).toContainText('Koper');
 await expect(page.locator('[data-sun-date]')).toHaveValue('2027-09-22');
 const comparison=page.locator('.editorial-note__intro a[href*="?date="]');
 await expect(comparison).toHaveCount(2);
 await comparison.last().click();
 await expect(page).toHaveURL(/\/lendava\/\?date=2027-09-25#izracun/);
 await expect(page.locator('[data-sun-date]')).toHaveValue('2027-09-25');
 await expect(page.locator('.planning-copy h2')).toContainText('Lendava');
});
test('solar slider skips the missing hour and identifies the repeated hour',async({page})=>{
 const input=page.locator('[data-sun-time]');
 const clock=page.locator('[data-sun-clock]');
 const zone=page.locator('[data-sun-time-note]');
 const position=async val=>input.evaluate((e,n)=>{ e.value=String(n); e.dispatchEvent(new Event('input',{bubbles:true})); }, val);
 await page.goto('/soncni-vzhod-in-zahod/maribor/?date=2027-03-28');
 await expect(input).toHaveAttribute('max','1379');
 await position(119); await expect(clock).toHaveText('01:59');
 await position(120); await expect(clock).toHaveText('03:00');
 await position(1379); await expect(clock).toHaveText('23:59');
 await page.goto('/soncni-vzhod-in-zahod/maribor/?date=2027-10-31');
 await expect(input).toHaveAttribute('max','1499');
 await position(150); await expect(clock).toHaveText('02:30');
 await expect(zone).toContainText('+2');
 await position(210); await expect(clock).toHaveText('02:30');
 await expect(zone).toContainText('+1');
 await position(1499); await expect(clock).toHaveText('23:59');
});

test('a slow solar script never discards the first interaction after a city switch', async ({page}) => {
 let releaseScript;
 const wait = new Promise(resolve => { releaseScript = resolve; });
 await page.goto('/soncni-vzhod-in-zahod/?date=2027-07-15');
 await chooseNecessaryCookies(page);
 await page.route(/\/sun(-[a-z0-9]+)?\.js(?:\?|$)/, async route => { await wait; await route.continue(); });
 await page.locator('[data-sun-city]').selectOption('koper');
 try {
   await expect(page.locator('main h1')).toContainText('Koper');
   await expect(page.locator('[data-sun-time]')).toBeDisabled();
   await expect(page.locator('[data-sun-play]')).toBeDisabled();
   await expect(page.locator('[data-sun-form]')).toHaveAttribute('inert','');
 } finally { releaseScript(); }
 const slider=page.locator('[data-sun-time]');
 await expect(slider).toBeEnabled();
 await slider.press('Home');
 await expect(page.locator('[data-sun-clock]')).toHaveText('00:00');
 await expect(page.locator('[data-sun-position]')).toContainText('pod obzorjem');
});

test('the sun example uses both the published clock time and the height the visitor enters', async ({page}) => {
 await page.goto('/soncni-vzhod-in-zahod/ljubljana/');
 await chooseNecessaryCookies(page);
 const demo=page.locator('[data-sun-inspect]');
 await expect(demo).toHaveCount(2);
 const first=demo.first();
 const reference=await first.locator('b').last().textContent();
 await first.click();
 await expect(page.locator('[data-sun-date]')).toHaveValue('2027-06-20');
 await expect(page.locator('[data-sun-clock]')).toHaveText('17:30');
 const output=page.locator('[data-sun-shadow]');
 await expect(output).toContainText(reference);
 const cm=page.locator('[data-sun-height]');
 await cm.fill('0');
 await expect(output).toContainText('Vnesite');
 await cm.fill('200');
 await expect(output).not.toContainText('Vnesite');
 const length = text => Number(text.match(/([0-9]+,[0-9]+) m/)[1].replace(',', '.'));
 expect(Math.abs(length(await output.textContent()) - 2 * length(reference))).toBeLessThan(.016);
 await demo.last().click();
 await expect(page.locator('[data-sun-clock]')).toHaveText('19:50');
 await expect(page.locator('[data-sun-shadow]')).toContainText(await demo.last().locator('b').last().textContent());
});

test('solar links retain the second 02:30 and reject a springtime gap', async ({page}) => {
 const root='/soncni-vzhod-in-zahod/maribor/';
 await page.goto(root+'?date=2027-10-31&time=02:30&fold=2#pot-sonca');
 await chooseNecessaryCookies(page);
 const time = page.locator('[data-sun-time]');
 await expect(time).toHaveValue('210');
 await expect(page.locator('[data-sun-clock]')).toHaveText('02:30');
 await expect(page.locator('[data-sun-time-note]')).toContainText('+1');
 await page.evaluate(()=>Object.defineProperty(navigator,'clipboard',{value:{writeText:async href=>{ window.lastSunLink=href; }}, configurable:true}));
 await page.locator('[data-sun-share]').click();
 const url=new URL(await page.evaluate(()=>window.lastSunLink));
 expect(url.searchParams.get('fold')).toBe('2');
 expect(url.searchParams.get('time')).toBe('02:30');
 await time.press('ArrowRight');
 await page.reload();
 await expect(time).toHaveValue('211');
 await page.goto(root+'?date=2027-03-28&time=02:30');
 await expect(page.locator('[data-sun-status]')).toContainText('ni veljavna');
 await expect(page.locator('[data-sun-clock]')).not.toHaveText('02:30');
});
