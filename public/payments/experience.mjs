import {sloveniaToday,dateLabel,calendarICS,download} from '../garden/calendar-tools.mjs';
// Today's transfers stay in the register. Only the pension calendar includes today as next.
function isUpcoming(event,today) {
  return event.source_id === 'zpiz' ? event.date >= today : event.date > today;
}
export function filterPayments(events,{category='all',month='all',upcoming=true,today=sloveniaToday()}={}) {
  return events.filter(event=>(category==='all'||event.category===category)&&(month==='all'||event.date.startsWith(month))&&(!upcoming||isUpcoming(event,today)));
}
export function nextPayment(events,category='all',today=sloveniaToday()) {
  return events.filter(event=>(category==='all'||event.category===category)&&isUpcoming(event,today)).sort((a,b)=>a.date.localeCompare(b.date)||a.id.localeCompare(b.id))[0]||null;
}
export function paymentEvents(events,categories,sources){return events.map(event=>({id:event.id,date:event.date,title:event.label || categories[event.category].label,description:`Objavljeni datum izplačila; mesec izvornega plana: ${event.plan_month}. Vir: ${sources[event.source_id].title}\n${sources[event.source_id].url}\nUvoz ICS je kopija, ki se ne posodablja samodejno. Datum ne potrjuje osebne upravičenosti ali ure priliva.`}));}

function init(root){
  const data=JSON.parse(root.querySelector('[data-payment-data]').textContent),get=selector=>root.querySelector(selector),benefit=get('[data-payment-benefit]'),month=get('[data-payment-month]'),upcoming=get('[data-payment-upcoming]'),status=get('[data-payment-status]');
  const register = get('[data-csd-register]');
  const body = register?.querySelector('tbody');
  const planRows = body ? [...body.children] : [];
  const byId = new Map(planRows.filter(row => row.dataset.paymentRow).map(row => [row.dataset.paymentRow, row]));
  // Use a single native control, including when only cached styles are available.
  // On narrow screens keep long benefit names in the results and shorten the menu.
  if (register && benefit && typeof ResizeObserver === 'function') {
    const compact = {
      'plan-2027': 'Načrt 2027',
      'starsevski-dodatek': 'Dodatek, rojstvo in rejnine',
      'druzinski-dodatki': 'Velika družina in nega otroka',
      'starsevska-nadomestila': 'Starševska nadomestila',
      'oskrbovalec': 'Družinski oskrbovalec',
      'druzinski-pomocnik': 'Poračun za pomočnika',
      'zdravstveni-prispevek': 'Prispevek pri trajni DSP',
      'socialna-pomoc-1': 'Socialna pomoč – I. obdelava',
      'socialna-pomoc-2': 'Socialna pomoč – II. obdelava'
    };
    const fitLabels = new ResizeObserver(entries => {
      for (const {target, contentRect} of entries) {
        const narrow = contentRect.width < (target === month ? 165 : 400);
        for (const option of target.options) {
          if (!compact[option.value]) continue;
          if (narrow) option.label = compact[option.value];
          else option.removeAttribute('label');
        }
      }
    });
    fitLabels.observe(month);
    fitLabels.observe(benefit);
  }
  let planOrder = true;
  const choices = get('[data-csd-choices]');
  const formEntries = [...root.querySelectorAll('[data-csd-benefits]')];
  function showForms(category) {
    if (!choices || choices.dataset.for === category) return;
    choices.dataset.for = category;
    const links = formEntries.filter(item => item.dataset.csdBenefits.split(' ').includes(category))
      .flatMap(item => [...item.querySelectorAll('[data-csd-action]')])
      .map(original => {
        const link = original.cloneNode(false);
        link.removeAttribute('data-csd-action');
        link.textContent = link.getAttribute('aria-label');
        return link;
      });
    get('[data-csd-links]').replaceChildren(...links);
    choices.hidden = links.length === 0;
  }
  const params=new URLSearchParams(location.search),allowedMonths=new Set(data.events.map(event=>event.date.slice(0,7)));
  if(benefit&&Object.hasOwn(data.categories,params.get('prejemek')))benefit.value=params.get('prejemek');
  const social2027 = data.kind === 'social' && data.plan_year === 2027;
  const downloadYear = social2027 ? 2027 : 2026;
  const requestedMonth = params.get('mesec');
  if (register && requestedMonth === 'plan-2027') month.value = requestedMonth;
  else if (allowedMonths.has(requestedMonth)) month.value = requestedMonth;
  else if (social2027) {
    const current = sloveniaToday().slice(0, 7);
    month.value = requestedMonth === 'all' || params.has('prejemek') ? 'all' :
      (current.startsWith('2027-') || current === '2028-01' ? current : '2027-01');
  }
  if (register) {
    upcoming.checked = params.get('prihodnji') === '1';
    const periods = [...allowedMonths].sort();
    register.querySelectorAll('[data-csd-step]').forEach(button => {
      button.addEventListener('click', () => {
        const target = periods[periods.indexOf(month.value) + Number(button.dataset.csdStep)];
        if (target) { month.value = target; upcoming.checked = false; update(); }
      });
    });
    const fromAnchor = () => {
      const period = location.hash.match(/^#plan-(2027-\d\d)$/)?.[1];
      if (!allowedMonths.has(period)) return;
      showPlan();
      document.getElementById('plan-' + period)?.scrollIntoView({block:'start'});
    };
    get('.csd-jump').addEventListener('click', showPlan);
    window.addEventListener('hashchange', fromAnchor);
    if (!requestedMonth) queueMicrotask(fromAnchor);
    register.querySelectorAll('[data-csd-controls], [data-payment-print], [data-payment-event], .csd-export').forEach(el => el.hidden = false);
  } else {
    // Keep the published schedule readable after its final confirmed date.
    // Explicit filters, including shared selections, still take precedence.
    const selection = params.get('prihodnji');
    upcoming.checked = selection === '1' || (selection !== '0' &&
      filterPayments(data.events, {month: month.value, category: benefit?.value || 'all'}).length > 0);
  }
  let visible=[];
  function updateNext(today,category){
    const next=nextPayment(data.events,category,today),date=get('[data-payment-next-date]'),countdown=get('[data-payment-next-countdown]'),mini=get('.payment-next-month');
    get('[data-payment-next-label]').textContent=next?(next.label || data.categories[next.category].label):'Preverite nov uradni koledar';
    date.textContent=next?dateLabel(next.date):'Ni potrjenega prihodnjega termina';
    if(next)date.setAttribute('datetime',next.date);else date.removeAttribute('datetime');
    get('[data-payment-next-weekday]').textContent=next?dateLabel(next.date,{weekday:'long'}):'';
    if(next){const days=Math.round((Date.parse(next.date+'T12:00:00Z')-Date.parse(today+'T12:00:00Z'))/86400000);countdown.textContent=days===0?'Danes, po objavljenem terminskem planu.':`Do objavljenega termina: ${days} ${days===1?'dan':'dni'}.`;get('.payment-year').textContent=next.date.slice(0,4);
      const [year,monthNumber,day]=next.date.split('-').map(Number),total=new Date(Date.UTC(year,monthNumber,0)).getUTCDate();mini.replaceChildren();
      for(let d=1;d<=total;d++){const cell=document.createElement('span');cell.textContent=d;if(d===1)cell.style.gridColumnStart=String((new Date(Date.UTC(year,monthNumber-1,1)).getUTCDay()+6)%7+1);cell.className=d===day?'is-payment-day':'';mini.append(cell);}mini.hidden=false;
    }else{countdown.textContent='Preverite mesečni pregled in nove objave pri ZPIZ oziroma CSD.';get('.payment-year').textContent=data.overview_year;mini.hidden=true;}
  }
  function update() {
    const today = sloveniaToday();
    const category = benefit?.value || 'all';
    showForms(category);
    const fullPlan = register && month.value === 'plan-2027';
    const pool = fullPlan ? data.events.filter(event => event.source_id === 'mddsz2027') : data.events;
    visible = filterPayments(pool, { category, month: fullPlan ? 'all' : month.value, upcoming: upcoming.checked, today });
    if (register && fullPlan !== planOrder) {
      body.replaceChildren(...(fullPlan ? planRows : data.events.map(event => byId.get(event.id))));
      planOrder = fullPlan;
    }
    if (fullPlan) {
      const groups = new Set(visible.map(e => e.plan_month));
      body.querySelectorAll('[data-csd-group]').forEach(row => row.hidden = !groups.has(row.dataset.csdGroup));
    }
    const ids = new Set(visible.map(event => event.id));
    root.querySelectorAll('[data-payment-row]').forEach(row => {
      row.hidden = !ids.has(row.dataset.paymentRow);
      row.classList.toggle('is-today', row.dataset.date === today);
    });
    root.querySelectorAll('[data-pay-period]').forEach(link => {
      if (month.value === link.dataset.payPeriod) link.setAttribute('aria-current','true');
      else link.removeAttribute('aria-current');
    });
    if (register) {
      const periods = [...allowedMonths].sort();
      const index = periods.indexOf(month.value);
      register.querySelectorAll('[data-csd-step]').forEach(button => {
        button.disabled = index < 0 || !periods[index + Number(button.dataset.csdStep)];
      });
      register.querySelector('table').hidden = !visible.length;
      get('[data-payment-print]').disabled = !visible.length;
    }
    const selectedLabel = data.categories[category]?.label;
    const count = 'Prikazani termini: ' + visible.length + ' od ' + data.events.length;
    const period = month.selectedOptions[0]?.textContent || '';
    const summary = [period, selectedLabel, upcoming.checked ? 'Samo prihodnji termini' : '', 'Število izplačil: ' + visible.length];
    get('[data-payment-count]').textContent = register ? summary.filter(Boolean).join(' · ') :
      (selectedLabel ? selectedLabel + '. ' + count : count);
    get('[data-payment-empty]').hidden = visible.length > 0;
    get('[data-payment-filtered-ics]').disabled = visible.length === 0;
    updateNext(today, category);
    const slug = category === 'all' ? (data.kind === 'pension' ? 'pokojnine' : 'socialni-transferji') : category;
    const downloadLink = get('[data-payment-download]');
    if (register && (month.value === '2028-01' || (month.value.startsWith('2026-') && slug === 'od2'))) {
      downloadLink.href = '/payments/socialni-transferji-2027.ics';
      downloadLink.textContent = 'Koledar 2027 (ICS)';
    } else if (/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(slug)) {
      const year = social2027 && month.value.startsWith('2026-') && slug !== 'od2' ? 2026 : downloadYear;
      downloadLink.href = '/payments/' + slug + '-' + year + '.ics';
      if (social2027) downloadLink.textContent = 'Koledar ' + year + ' (ICS)';
    }
    else downloadLink.removeAttribute('href');
  }
  root.querySelectorAll('[data-pay-period]').forEach(link => {
    link.addEventListener('click', () => {
      month.value = link.dataset.payPeriod;
      if (benefit) benefit.value='all';
      upcoming.checked=false;
      update();
    });
  });
  [benefit,month,upcoming].filter(Boolean).forEach(control=>control.addEventListener('change',update));
  function showPlan() {
    if (benefit) benefit.value = 'all';
    month.value = register ? 'plan-2027' : 'all';
    upcoming.checked = false;
    update();
  }
  get('[data-payment-reset]').addEventListener('click',showPlan);
  root.querySelectorAll('[data-payment-event]').forEach(button=>button.addEventListener('click',()=>{const event=data.events.find(item=>item.id===button.dataset.paymentEvent);download(calendarICS(paymentEvents([event],data.categories,data.sources),'Izplačilo · Koledar365',{stamp:'20261219T000000Z'}),`${event.id}.ics`,'text/calendar;charset=utf-8');status.textContent='Termin je pripravljen za uvoz v koledar.';}));
  get('[data-payment-filtered-ics]').addEventListener('click',()=>{download(calendarICS(paymentEvents(visible,data.categories,data.sources),'Izplačila · Koledar365',{stamp:'20261219T000000Z'}),'izbrana-izplacila.ics','text/calendar;charset=utf-8');status.textContent=`Koledar vsebuje ${visible.length} prikazanih terminov. Uvoz ni samodejna naročnina.`;});
  get('[data-payment-print]').addEventListener('click',()=>window.print());
  get('[data-payment-share]').addEventListener('click',async()=>{const url=new URL(location.href);url.search='';if(benefit&&benefit.value!=='all')url.searchParams.set('prejemek',benefit.value);if(social2027||month.value!=='all')url.searchParams.set('mesec',month.value);url.searchParams.set('prihodnji',upcoming.checked?'1':'0');url.hash=register?'terminski-plan-2027':'koledar-izplacil';try{await navigator.clipboard.writeText(url.href);status.textContent='Povezava do izbora je kopirana.';}catch{status.textContent='Povezava do izbora: '+url.href;}});
  update();
  root.dataset.ready='true';
  let renderedDay = sloveniaToday();
  function refreshDay() {
    const day = sloveniaToday();
    if (day === renderedDay) return;
    renderedDay = day;
    update();
  }
  setInterval(refreshDay, 60000);
  document.addEventListener('visibilitychange', () => { if (!document.hidden) refreshDay(); });
  window.addEventListener('pageshow', event => { if (event.persisted) refreshDay(); });
}
if(typeof document!=='undefined')document.querySelectorAll('[data-payment-calendar]').forEach(init);
