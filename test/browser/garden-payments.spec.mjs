import {test,expect} from '@playwright/test';
import {chooseNecessaryCookies as dismiss} from './cookie-helpers.mjs';
const downloadedText=async download=>{const stream=await download.createReadStream();let value='';for await(const chunk of stream)value+=chunk.toString('utf8');return value;};

test('garden filter and private plan support real edit, persistence, backup and ICS',async({page})=>{
  await page.addInitScript(()=>{if(crypto.randomUUID)Object.defineProperty(crypto,'randomUUID',{value:undefined,configurable:true});});
  await page.goto('/setveni-koledar/');await dismiss(page);await expect(page.locator('[data-garden]')).toHaveAttribute('data-ready','true');
  await page.locator('[data-garden-search]').fill('cesen');await expect(page.locator('[data-garden-row]:visible')).toHaveCount(1);
  await page.locator('[data-garden-reset]').click();await expect(page.locator('[data-garden-row]:visible')).toHaveCount(16);
  await page.locator('#garden-plan-date').fill('2027-03-10');await page.locator('#garden-plan-note').fill('Greda 2; česen, solata');await page.locator('[data-garden-save]').click();
  await expect(page.locator('.garden-plan-item')).toHaveCount(1);await expect(page.locator('[data-garden-status]')).toContainText('Načrt je shranjen');await page.reload();await expect(page.locator('.garden-plan-item')).toHaveCount(1);
  await page.locator('.garden-plan-item').getByRole('button',{name:'Uredi',exact:true}).click();await page.locator('#garden-plan-date').fill('2027-03-11');await page.locator('[data-garden-save]').click();
  await expect(page.locator('.garden-plan-item time')).toHaveAttribute('datetime','2027-03-11');
  const [ics]=await Promise.all([page.waitForEvent('download'),page.locator('[data-garden-ics]').click()]);const calendar=await downloadedText(ics);
  expect(calendar).toContain('DTSTART;VALUE=DATE:20270311');expect(calendar).toContain('DTEND;VALUE=DATE:20270312');expect(calendar).toContain('Greda 2\\; česen\\, solata');
  const [json]=await Promise.all([page.waitForEvent('download'),page.locator('[data-garden-backup]').click()]);const backup=await downloadedText(json);expect(JSON.parse(backup).tasks).toHaveLength(1);
  await page.locator('.garden-plan-item').getByRole('button',{name:'Odstrani',exact:true}).click();await expect(page.locator('.garden-plan-item')).toHaveCount(0);
  await page.locator('[data-garden-import]').setInputFiles({name:'vrt.json',mimeType:'application/json',buffer:Buffer.from(backup)});await expect(page.locator('.garden-plan-item')).toHaveCount(1);
});

test('plant details and the add button stay readable while the garden months scroll',async({page})=>{
  await page.setViewportSize({width:320,height:780});
  await page.goto('/setveni-koledar/');
  await dismiss(page);
  await page.locator('#garden-search').fill('paradiznik');
  const row=page.locator('[data-garden-row]:visible');
  const scrolling=page.locator('.garden-timeline-wrap');
  const add=row.locator('[data-garden-pick]');
  await expect(row).toHaveCount(1);
  await row.locator('[data-garden-details]').click();
  const detail=page.locator('.garden-detail-row:visible .garden-plant-detail');

  for(const amount of [0,1000]){
    await scrolling.evaluate((element,left)=>{element.scrollLeft=left;},amount);
    const [frame,button,copy]=await Promise.all([scrolling.boundingBox(),add.boundingBox(),detail.boundingBox()]);
    for(const item of [button,copy]){
      expect(item.x).toBeGreaterThanOrEqual(frame.x-1);
      expect(item.x+item.width).toBeLessThanOrEqual(frame.x+frame.width+1);
    }
    expect(button.width).toBeGreaterThanOrEqual(44);
  }

  const plant=await row.getAttribute('data-garden-row');
  await add.click();
  await expect(page.locator('[data-garden-plan-form] [name=plant]')).toHaveValue(plant);
});

test('pensions use the December 29 official exception and export the filtered date',async({page})=>{
  await page.clock.setFixedTime(new Date('2026-10-21T12:00:00Z'));await page.goto('/izplacila-pokojnin/');await dismiss(page);
  await expect(page.locator('[data-payment-next-date]')).toHaveAttribute('datetime','2026-10-30');
  await expect(page.locator('.payment-next-month span').first()).toHaveCSS('grid-column-start','4');
  await page.locator('[data-payment-upcoming]').uncheck();await expect(page.locator('[data-payment-row]:visible')).toHaveCount(12);
  await page.locator('[data-payment-month]').selectOption('2026-12');await expect(page.locator('[data-payment-row]:visible')).toHaveCount(1);
  const [file]=await Promise.all([page.waitForEvent('download'),page.locator('[data-payment-filtered-ics]').click()]);const calendar=await downloadedText(file);
  expect(calendar.match(/BEGIN:VEVENT/g)).toHaveLength(1);expect(calendar).toContain('DTSTART;VALUE=DATE:20261229');
});

test('the payment date and all month cells remain readable together on phones and tablets', async ({page}) => {
  await page.clock.setFixedTime(new Date('2026-10-21T12:00:00Z'));
  for (const route of ['/izplacila-pokojnin/', '/izplacila-socialnih-transferjev/']) {
    await page.goto(route);
    await dismiss(page);
    const month = page.locator('.payment-next-month');
    for (const width of [320, 390, 530, 600, 760, 768, 1024]) {
      await page.setViewportSize({width, height: 900});
      const cellsFit = await month.evaluate(grid => {
        const card = grid.closest('.payment-next').getBoundingClientRect();
        const month = grid.getBoundingClientRect();
        const date = grid.closest('.payment-next').querySelector('.payment-next-date').getBoundingClientRect();
        const overlapsDate = month.left < date.right && month.right > date.left &&
          month.top < date.bottom && month.bottom > date.top;
        return !overlapsDate && month.right <= card.right && [...grid.children].every(cell => {
          const rect = cell.getBoundingClientRect();
          return rect.left >= month.left && rect.right <= month.right + 1 && rect.width >= 16;
        });
      });
      expect(cellsFit, route + ' at ' + width).toBe(true);
    }
  }
});

test('payment coverage ends honestly and preserves the single January carry-over',async({page})=>{
  await page.clock.setFixedTime(new Date('2027-01-06T12:00:00Z'));await page.goto('/izplacila-pokojnin/');await dismiss(page);
  await expect(page.locator('[data-payment-next-date]')).toContainText('Ni potrjenega');await expect(page.locator('[data-payment-next-date]')).not.toHaveAttribute('datetime',/\d/);
  await expect(page.locator('[data-payment-upcoming]')).not.toBeChecked();
  await expect(page.locator('[data-payment-row]:visible')).toHaveCount(12);
  await page.goto('/izplacila-pokojnin/?prihodnji=1');
  await expect(page.locator('[data-payment-upcoming]')).toBeChecked();
  await expect(page.locator('[data-payment-empty]')).toBeVisible();
  await expect(page.locator('[data-payment-row]:visible')).toHaveCount(0);
  await page.goto('/izplacila-socialnih-transferjev/?mesec=2027-01&prihodnji=0');
  await expect(page.locator('[data-payment-row]:visible')).toHaveCount(12);
  await expect(page.locator('[data-payment-row]:visible').first()).toContainText(/december 2026/i);
});

test('2027 pension limits and transfer publication status stay distinct from confirmed downloads', async ({page}) => {
  await page.goto('/izplacila-pokojnin/');
  await dismiss(page);
  await expect(page.locator('[data-payment-2027-month]')).toHaveCount(12);
  await expect(page.locator('[data-payment-2027-month="2027-01"] time')).toHaveAttribute('datetime', '2027-01-29');
  await expect(page.locator('[data-payment-2027-month="2027-12"]')).toContainText('Najpozneje');
  await expect(page.locator('[data-payment-download]')).toHaveAttribute('href', '/payments/pokojnine-2026.ics');
  await expect(page.locator('#kako-do-izplacila').getByRole('link', {name: 'Uradna zahteva in dokazila'})).toBeVisible();

  await page.goto('/izplacila-socialnih-transferjev/');
  await expect(page.locator('article.payment-page table')).toHaveCount(1);
  await expect(page.locator('[data-payment-month] option[value^="2027-"]')).toHaveCount(12);
  await page.locator('.csd-jump').click();
  await expect(page.locator('[data-csd-group]:visible')).toHaveCount(12);
  await expect(page.locator('[data-payment-row]:visible')).toHaveCount(154);
  await expect(page.locator('[data-payment-download]')).toHaveAttribute('href','/payments/socialni-transferji-2027.ics');
  await expect(page.locator('[data-plan-row]')).toHaveCount(154);
  await expect(page.locator('[data-plan-row="159"] .csd-date time')).toHaveAttribute('datetime','2028-01-03');
  await page.locator('[data-payment-month]').selectOption('2027-10');
  await expect(page.locator('[data-payment-row]:visible')).toHaveCount(15);
  const forms = page.locator('#kako-do-izplacila');
  await expect(forms.locator('[data-csd-action="online"]')).toHaveCount(12);
  await expect(forms.locator('[data-csd-action="pdf"]')).toHaveCount(3);
  await expect(forms.locator('[data-csd-action="word"]')).toHaveCount(3);
  await expect(forms.getByRole('link', {name:'Prenesi Word – Varstveni dodatek'})).toHaveAttribute('href', 'https://e-uprava.gov.si/.download/vloge/datoteka?file=21430');
  await expect(forms.getByRole('link', {name:'Prenesi PDF – Izredna denarna socialna pomoč'})).toHaveAttribute('href', 'https://e-uprava.gov.si/.download/vloge/datoteka?file=22475');
  await expect(forms.getByRole('link', {name:/Začni vlogo – Otroški dodatek/})).toHaveAttribute('href', 'https://e-uprava.gov.si/storitve/pripraviObrazec.esju?id=8328');
  await expect(page.locator('.payment-actions .csd-jump')).toHaveAttribute('href','#terminski-plan-2027');
});

test('the pension cards stay uniform and the social schedule fits each viewport', async ({page}) => {
  for (const path of ['/izplacila-socialnih-transferjev/', '/izplacila-pokojnin/']) {
    await page.goto(path);
    await dismiss(page);
    await page.evaluate(() => document.fonts.ready);
    if (path === '/izplacila-socialnih-transferjev/') {
      await page.locator('[data-payment-reset]').click();
      for (const width of [320,390,470,768,1024,1440]) {
        await page.setViewportSize({width,height:900});
        await expect(page.locator('[data-csd-group]:visible')).toHaveCount(12);
        const filters = page.locator('[data-csd-controls]');
        await expect(filters.locator('select')).toHaveCount(2);
        await expect(filters.locator('.csd-stepper > select, .csd-benefit > select')).toHaveCount(2);
        await expect(filters.locator('.csd-value')).toHaveCount(0);
        const centered = await filters.evaluate(el => {
          const [prev, month, next] = [...el.querySelectorAll('.csd-stepper > *')].map(n => n.getBoundingClientRect());
          return [prev, next].every(b => Math.abs(b.height - month.height) < 1 && Math.abs(b.y - month.y) < 1)
            && Math.abs((month.x - prev.right) - (next.x - month.right)) < 1
            && [...el.querySelectorAll('select')].every(n => getComputedStyle(n).textAlign === 'center');
        });
        expect(centered, 'Payment filter alignment at ' + width).toBe(true);
        expect(await page.locator('.csd-plan :is(button,td,th,select)').evaluateAll(nodes =>
          nodes.filter(n => n.clientWidth && n.scrollWidth>n.clientWidth+1).map(n=>n.textContent))).toEqual([]);
      }
      continue;
    }
    const cards = page.locator('[data-payment-2027-month]');
    await expect(cards).toHaveCount(12);
    for (const width of [320, 390, 768, 1024, 1440]) {
      await page.setViewportSize({ width, height: 920 });
      const bounds = await cards.evaluateAll(items => items.map(item => {
        const { width, height } = item.getBoundingClientRect();
        return { width, height, overflow: item.scrollWidth > item.clientWidth + 1 || item.scrollHeight > item.clientHeight + 1 };
      }));
      for (const axis of ['width', 'height']) {
        const values = bounds.map(b => b[axis]);
        expect(Math.max(...values) - Math.min(...values), path + ' ' + width + ' ' + axis).toBeLessThanOrEqual(1);
      }
      expect(bounds.some(b => b.overflow)).toBe(false);
      const wrappedMonths = await cards.locator('h3').evaluateAll(items =>
        items.filter(h => h.getBoundingClientRect().height > parseFloat(getComputedStyle(h).lineHeight) + 1)
          .map(h => h.textContent));
      expect(wrappedMonths, path + ' month labels at ' + width).toEqual([]);
    }
  }
});

test('annual net and income tax use year-specific thresholds and reconcile withheld tax once', async ({page}) => {
  await page.goto('/kalkulator-dohodnine/');
  await dismiss(page);
  const form = page.locator('[data-sl-calculator="annual_tax"] form');
  const results = page.locator('[data-sl-result]');
  const compute = () => form.getByRole('button', {name: 'Izračunaj'}).click();

  await compute();
  await expect(results).toContainText('19291,55');
  await expect(results).toContainText('Predvideno vračilo');
  await expect(results).toContainText('149,49');

  await form.locator('[name="year"]').selectOption('2026');
  await compute();
  await expect(results).toContainText('19141,17');
  await expect(results).toContainText('Predvideno doplačilo');
  await expect(results).toContainText('0,89');

  await form.locator('[name="advance"]').fill('25000');
  await compute();
  await expect(results).toContainText('ne smejo presegati bruto plač');
});

test('new source-led tools and methodology fit a 320px phone with one main heading',async({page})=>{
  await page.setViewportSize({width:320,height:844});const errors=[];page.on('pageerror',error=>errors.push(error.message));
  for(const route of ['/setveni-koledar/','/izplacila-pokojnin/','/izplacila-socialnih-transferjev/','/viri-in-metodologija/']){
    await page.goto(route);await dismiss(page);await expect(page.locator('main h1')).toHaveCount(1);
    expect(await page.evaluate(()=>document.documentElement.scrollWidth)).toBeLessThanOrEqual(320);
    await expect(page.locator('link[rel=canonical]')).toHaveAttribute('href','https://koledar365.si'+route);
  }
  expect(errors).toEqual([]);
});

test('a comparison survives editing, clears explicitly and never confuses tax due with a refund', async ({page}) => {
  await page.goto('/kalkulator-dohodnine/');
  await dismiss(page);
  const panel = page.locator('[data-sl-calculator="annual_tax"]');
  const pin = panel.locator('[data-sl-compare]');
  const ref = panel.locator('#sl-reference');
  const results = panel.locator('[data-sl-result]');
  await pin.click();
  await expect(ref).toContainText('2027');
  await expect(ref).toContainText('19291,55');
  await panel.locator('[name="year"]').selectOption('2026');
  await expect(results).not.toContainText('19291,55');
  await panel.locator('form [type="submit"]').click();
  await expect(results.locator('dd').first()).toContainText('Prej 19291,55');
  await expect(results.locator('dd').nth(1)).not.toContainText('Prej');
  await expect(ref).toContainText('Predvideno vračilo');
  await expect(results).toContainText('Predvideno doplačilo');
  await pin.click();
  await expect(ref).toBeHidden();
  await expect(results).not.toContainText('Prej');
  await pin.click();
  await page.reload();
  await expect(ref).toBeHidden();
});

test('worked examples match the calculator, including one cent either side of the benefit threshold', async ({page}) => {
  await page.clock.setFixedTime(new Date('2026-12-12T12:00Z'));
  const examples = [
    ['kalkulator-ddv', {amount: '244', direction: 'remove', rate: '22'}, ['200,00', '44,00']],
    ['kalkulator-ddv', {amount: '54.75', direction: 'remove', rate: '9.5'}, ['50,00', '4,75']],
    ['kalkulator-dohodnine', {year: '2026', gross: '30000', contributions: '7400', advance: '3500', relief: '0'}, ['17048,07', '3460,36', '39,64']],
    ['kalkulator-place', {gross: '2000'}, ['1310,30', '188,34', '462,00']],
    ['nadomestilo-za-brezposelnost', {base: '3000'}, ['1926,44', '1630,07']],
    ['otroski-dodatek', {income: '711.13', order: '0', school: 'primary'}, ['39,32']],
    ['otroski-dodatek', {income: '711.13', order: '1', school: 'primary'}, ['49,21']],
    ['pomoc-ob-rojstvu-otroka', {due: '2027-06-15', birth: '2027-06-09'}, ['16. april 2027', '8. avgust 2027', 'Primer za prihodnji datum rojstva']],
    ['starsevski-dodatek', {due: '2027-04-15', birth: '2027-03-31'}, ['16. marec 2027', '30. april 2027', 'Primer za prihodnji datum rojstva']],
    ['starsevski-dopust', {due: '2027-04-15', transfer: '1', days: '60'}, ['18. marec 2027', '220 dni', '100 dni']],
    ['znizano-placilo-vrtca', {income: '711.12', price: '640', exemption: 'none'}, ['224,00', '35 %']],
    ['znizano-placilo-vrtca', {income: '711.13', price: '640', exemption: 'none'}, ['275,20', '43 %']],
  ];
  for (const [slug, fields, expected] of examples) {
    await page.goto('/' + slug + '/');
    await dismiss(page);
    const form = page.locator('[data-sl-calculator] form');
    for (const [name, value] of Object.entries(fields)) {
      const control = form.locator('[name="' + name + '"]');
      if (await control.evaluate(el => el.tagName === 'SELECT')) await control.selectOption(value);
      else await control.fill(value);
    }
    await form.locator('[type="submit"]').click();
    const results = page.locator('[data-sl-result]');
    for (const value of expected) await expect(results, slug + ' ' + JSON.stringify(fields)).toContainText(value);
  }
});
