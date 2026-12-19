import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {calendarICS} from '../../public/garden/calendar-tools.mjs';
import {paymentEvents} from '../../public/payments/experience.mjs';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'../..'),directory=path.join(root,'public/payments');
const data=JSON.parse(fs.readFileSync(path.join(directory,'data.json'),'utf8'));
const historical = data.events.filter(e => e.source_id !== 'mddsz2027');
const selections=Object.entries(data.categories).filter(([,c]) => c.source_id !== 'mddsz2027').map(([id,category])=>[id,category.label,historical.filter(event=>event.category===id)]);
selections.push(['socialni-transferji','Socialni transferji',data.events.filter(event=>event.source_id==='csd')]);
for(const [id,name,events] of selections){fs.writeFileSync(path.join(directory,`${id}-2026.ics`),calendarICS(paymentEvents(events,data.categories,data.sources),`${name} 2026 · Koledar365`));}
console.log(JSON.stringify({calendars:selections.length,events:data.events.length}));

// The annual download is based on the date money is paid, regardless of the plan month.
const yearEvents = data.events.filter(e => e.source_id !== 'zpiz' && e.date.startsWith('2027-'));
if (yearEvents.length !== 154 || new Set(yearEvents.map(e=>e.id)).size !== 154) throw Error('Unexpected annual payment count');
for (const key of ['socialni-transferji', ...new Set(yearEvents.map(e => e.category))]) {
  const all = key === 'socialni-transferji';
  const records = all ? yearEvents : yearEvents.filter(e => e.category === key);
  const name = all ? 'Socialni transferji' : data.categories[key].label;
  const text = calendarICS(paymentEvents(records, data.categories, data.sources), name+' 2027 · Koledar365', {stamp:'20261219T000000Z'});
  fs.writeFileSync(path.join(directory, key+'-2027.ics'),text);
}
