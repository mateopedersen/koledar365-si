'use strict';
const $=(s,root=document)=>root.querySelector(s), $$=(s,root=document)=>[...root.querySelectorAll(s)];
const csrf=()=>$('meta[name="csrf-token"]')?.content;
const store={get(key,fallback){try{return JSON.parse(localStorage.getItem(key))??fallback}catch{return fallback}},set(key,value){try{localStorage.setItem(key,JSON.stringify(value));return true}catch{return false}}};
function say(node,message,error=false){if(node){node.textContent=message;node.classList.toggle('error',error)}}
async function api(url,data){const response=await fetch(url,{method:'POST',headers:{'Content-Type':'application/json','X-CSRF-Token':csrf(),'Accept':'application/json'},body:JSON.stringify(data)});const body=await response.json();if(!response.ok)throw new Error(body.error||'Zahteva ni uspela. Poskusite znova.');return body}
function downloadBlob(blob,name){return globalThis.Calendar365Downloads.save(blob,name)}
function formObject(form){const out={};for(const [key,value] of new FormData(form)){if(key.endsWith('[]'))(out[key.slice(0,-2)]??=[]).push(value);else out[key]=value}return out}
$$('[data-print]').forEach(b=>b.addEventListener('click',()=>window.print()));
// Keep Tab at the ends of an open native dialog within its controls. Native
// Escape and close() still restore focus to the element that opened it.
document.addEventListener('keydown',event=>{
 if(event.key!=='Tab')return;
 const dialog=event.target.closest('dialog[open]');if(!dialog)return;
 const controls=[...dialog.querySelectorAll('a[href],button,input,select,textarea,[tabindex]')].filter(el=>!el.disabled&&el.tabIndex>=0&&el.getClientRects().length);
 if(!controls.length){event.preventDefault();return}
 const first=controls[0],last=controls.at(-1);
 if(event.shiftKey&&document.activeElement===first){event.preventDefault();last.focus()}
 else if(!event.shiftKey&&document.activeElement===last){event.preventDefault();first.focus()}
});
try{localStorage.removeItem('k365.theme')}catch{}
$$('.api-form').forEach(form=>form.addEventListener('submit',async e=>{e.preventDefault();const result=$('.result',form),button=$('button',form);button.disabled=true;say(result,'Računamo …');try{const body=await api(form.action,formObject(form));say(result,body.result);if(body.countdown)document.dispatchEvent(new CustomEvent('k365:countdown',{detail:body.countdown}));if(body.entries){if(form.id==='shift-form'){const from=form.elements.from.value,to=form.elements.to.value;const key=entry=>[entry.date,entry.code||'',entry.title||'',entry.person||'',entry.time||'',entry.end_time||''].join('\u0000');plannerEntries=plannerEntries.filter(entry=>!(entry.source==='shift-cycle'&&entry.date>=from&&entry.date<=to));const seen=new Set(plannerEntries.map(key));const added=body.entries.map(entry=>({...entry,source:'shift-cycle'})).filter(entry=>{const signature=key(entry);if(seen.has(signature))return false;seen.add(signature);return true});plannerEntries.push(...added);say(result,`${body.result} ${added.length} novih vnosov. Osebni vnosi in drugi zapisi so ohranjeni.`)}else plannerEntries=body.entries;savePlannerEntries();renderPlannerEntries()}}catch(error){say(result,error.message,true)}finally{button.disabled=false}}));
let personal=store.get('k365.personal.v1',{events:[],notes:{}});const planner=$('#personal-planner');
function savePersonal(){
 const saved=store.set('k365.personal.v1',personal);
 if(!saved)say($('#personal-status'),'Shramba ni na voljo. Shranite varnostno kopijo.',true);
 return saved;
}
const personalReminderFormat = new Intl.DateTimeFormat('sl-SI', {
  timeZone: 'Europe/Ljubljana', dateStyle: 'medium', timeStyle: 'short'
});
function appendPersonalReminder(container, entry) {
  if (!entry.reminder_at || !Number.isFinite(Date.parse(entry.reminder_at))) return;
  const note = document.createElement('small');
  note.className = 'personal-reminder';
  note.textContent = `Opomnik · ${personalReminderFormat.format(new Date(entry.reminder_at))}`;
  container.append(note);
}
function personalDates(entry) {
  if (!entry.end_date || entry.end_date <= entry.date) return [entry.date];
  const dates = $$('td[data-date]').map(cell => cell.dataset.date);
  return [...new Set(dates.filter(date => date >= entry.date && date <= entry.end_date))];
}
const dayNotesInput=$('#day-notes');
const dateNotesCalendar=$('[data-calendar-notes]');
const dateNotesDialog=$('#calendar-note-dialog');
const dateNoteTools=globalThis.CalendarDateNoteTools;
const noteDateFormat=new Intl.DateTimeFormat('sl-SI',{timeZone:'UTC',dateStyle:'long'});
function paintCalendarNote(cell,text) {
 let note=$('.calendar-day-note',cell);
 if(!dateNoteTools.hasContent(cell.dataset.noteDate,text)){note?.remove();return}
 if(!note){
  note=document.createElement('p');
  note.className='calendar-day-note';
  ($('.date-events',cell)||cell).append(note);
 }
 note.textContent=text?.trim()||'';
 dateNoteTools.apply(note,dateNoteTools.read(cell.dataset.noteDate));
}
function saveCalendarNote(date,text,format) {
 const value=text.trim();
 dateNoteTools.save(date,value,format);
 if(value)personal.notes[date]=value;
 else delete personal.notes[date];
 if(planner?.dataset.selectedDate===date)dayNotesInput.value=value;
 for(const cell of $$('[data-note-date="'+date+'"]',dateNotesCalendar))paintCalendarNote(cell,value);
 const saved=savePersonal();
 say($('#notes-status'),saved?'Zapisek je na koledarju.':'Zapisek je na koledarju. Shramba brskalnika ni na voljo.',!saved);
}
if(dateNotesCalendar&&dateNotesDialog&&dayNotesInput&&dateNoteTools){
 const notesText=$('#calendar-note-text');
 const events=$('[data-calendar-note-events]');
 const eventOptions=$('div',events);
 let selectedCell, selectedFormat;
 function openDateNote(cell) {
  selectedCell=cell;
  const date=cell.dataset.noteDate;
  dateNotesDialog.returnValue='';
  $('[data-calendar-note-date]',dateNotesDialog).textContent=noteDateFormat.format(new Date(date+'T12:00Z'));
  $('[data-note-day-link]',dateNotesDialog).href='/?date='+date+'&view=day#personal-planner';
  notesText.value=planner.dataset.selectedDate===date?dayNotesInput.value:personal.notes[date]||'';
  selectedFormat=dateNoteTools.toolbar(notesText,date);
  eventOptions.replaceChildren();
  const titles=new Set($$('.event-label[href], :scope > a[href]:not(.date-link)',cell).filter(link=>!link.hidden).map(link=>link.title||link.textContent.trim()));
  for(const title of titles){
   const button=document.createElement('button');
   button.type='button';
   button.textContent=title;
   button.addEventListener('click',()=>{
    const next=[notesText.value.trim(),title].filter(Boolean).join('\n');
    if(!notesText.value.split('\n').includes(title)&&next.length<=notesText.maxLength)notesText.value=next;
    notesText.focus();
   });
   eventOptions.append(button);
  }
  events.hidden=!titles.size;
  dateNotesDialog.showModal();
 }
 for(const cell of $$('.calendar td[data-date]:not(.outside),.week-view section[data-date]',dateNotesCalendar)){
  const date=cell.dataset.date;
  cell.dataset.noteDate=date;
  const trigger=$('.date-link, h3 > a',cell);
  trigger?.setAttribute('aria-haspopup','dialog');
  cell.addEventListener('click',event=>{
   if(event.metaKey||event.ctrlKey||event.shiftKey||event.altKey||window.getSelection()?.toString())return;
   const control=event.target.closest('a,button,input,select,textarea');
   if(control&&control!==trigger)return;
   event.preventDefault();
   trigger?.focus({preventScroll:true});
   openDateNote(cell);
  });
  paintCalendarNote(cell,personal.notes[date]);
 }
 dayNotesInput.addEventListener('input',()=>{
  for(const cell of $$('[data-note-date="'+planner.dataset.selectedDate+'"]',dateNotesCalendar))paintCalendarNote(cell,dayNotesInput.value);
 });
 $('#save-notes').addEventListener('click',()=>saveCalendarNote(planner.dataset.selectedDate,dayNotesInput.value));
 dateNotesDialog.addEventListener('close',()=>{
  const action=dateNotesDialog.returnValue;
  if(!selectedCell||!['save','print'].includes(action))return;
  saveCalendarNote(selectedCell.dataset.noteDate,notesText.value,selectedFormat);
  if(action==='print')requestAnimationFrame(()=>window.print());
 });
}
function renderPersonal(){if(!planner)return;const selected=planner.dataset.selectedDate,root=$('#personal-events');root.replaceChildren();const rows=personal.events.filter(e=>e.date===selected||(selected>e.date&&selected<=e.end_date)||(e.repeat==='yearly'&&e.date.slice(5)===selected.slice(5)));if(!rows.length){const p=document.createElement('p');p.className='empty';p.textContent='Za ta dan še ni osebnih zapisov.';root.append(p)}for(const event of rows){const row=document.createElement('div');row.className='personal-item'+(event.done?' done':'');row.dataset.category=event.category||'personal';const text=document.createElement('div');text.textContent=[event.time,event.title].filter(Boolean).join(' · ');appendPersonalReminder(text,event);row.append(text);if(event.kind==='task'){const complete=document.createElement('button');complete.textContent=event.done?'Označi kot nedokončano':'Označi kot dokončano';complete.addEventListener('click',()=>{event.done=!event.done;savePersonal();renderPersonal()});row.append(complete)}const edit=document.createElement('button');edit.textContent='Uredi';edit.addEventListener('click',()=>{const form=$('#personal-form');for(const key of ['uid','title','date','time','kind','repeat','category'])form.elements[key].value=event[key]||'';$('#event-editor').open=true;form.elements.title.focus()});row.append(edit);const del=document.createElement('button');del.textContent='Izbriši';del.addEventListener('click',()=>{personal.events=personal.events.filter(e=>e.uid!==event.uid);savePersonal();renderPersonal()});row.append(del);root.append(row)}requestAnimationFrame(()=>{renderQuickTasks();filterCalendar()});$('#day-notes').value=personal.notes[selected]||'';if(dateNotesCalendar)for(const cell of $$('[data-note-date]',dateNotesCalendar))paintCalendarNote(cell,personal.notes[cell.dataset.noteDate]);$$('.personal-dot').forEach(x=>x.remove());for(const event of personal.events)for(const date of personalDates(event)){const cell=$(`td[data-date="${date}"] .date-events`);if(cell){const dot=document.createElement('span');dot.className='event-label personal-dot';dot.textContent=[event.time,event.title].filter(Boolean).join(' ');dot.dataset.category=event.category||'personal';cell.append(dot)}}}
if(planner){renderPersonal();$('#personal-form').addEventListener('submit',e=>{e.preventDefault();const form=e.currentTarget,entry=formObject(form);entry.uid=entry.uid||crypto.randomUUID();const found=personal.events.find(x=>x.uid===entry.uid);if(found)Object.assign(found,entry);else personal.events.push(entry);savePersonal();form.reset();form.elements.uid.value='';form.elements.date.value=planner.dataset.selectedDate;$('#event-editor').open=false;renderPersonal()});$('#cancel-event').addEventListener('click',()=>{$('#personal-form').reset();$('#personal-form').elements.uid.value='';$('#event-editor').open=false});$('#backup-data').addEventListener('click',()=>downloadBlob(new Blob([JSON.stringify(personal,null,2)],{type:'application/json'}),'koledar365-osebna-kopija.json'));$('#restore-data').addEventListener('change',async e=>{try{const file=e.target.files[0];if(!file||file.size>1000000)throw new Error('Izberite veljavno datoteko do 1 MB.');const data=JSON.parse(await file.text());if(!Array.isArray(data.events)||data.events.length>500||!data.notes||typeof data.notes!=='object'||data.events.some(x=>typeof x.title!=='string'||!/^\d{4}-\d{2}-\d{2}$/.test(x.date)))throw new Error('Kopija ni veljavna.');personal=data;savePersonal();renderPersonal();say($('#personal-status'),'Varnostna kopija je obnovljena.')}catch(error){say($('#personal-status'),error.message,true)}});$('#export-ics').addEventListener('click',async()=>{try{if(!personal.events.length)throw new Error('Ni osebnih dogodkov za izvoz. Najprej dodaj dogodek.');const response=await fetch('/ics/izvoz/',{method:'POST',headers:{'Content-Type':'application/json','X-CSRF-Token':csrf()},body:JSON.stringify({events:personal.events})});if(!response.ok)throw new Error('Izvoz ni uspel. Preverite datume.');downloadBlob(await response.blob(),'koledar365-moj-koledar.ics')}catch(error){say($('#personal-status'),error.message,true)}});$('#ics-file').addEventListener('change',async e=>{try{const file=e.target.files[0];if(!file||file.size>1000000)throw new Error('Največja velikost datoteke je 1 MB.');const data=await api('/ics/uvoz/',{ics:await file.text()});let added=0;for(const event of data.events){const existing=personal.events.find(x=>x.uid===event.uid);if(existing)Object.assign(existing,event);else{personal.events.push(event);added++}}savePersonal();renderPersonal();say($('#personal-status'),`Uvoz je končan. Novi dogodki: ${added}.`)}catch(error){say($('#personal-status'),error.message,true)}});$('#show-holidays')?.addEventListener('change',e=>document.body.classList.toggle('hide-holidays',!e.target.checked));$('#show-personal')?.addEventListener('change',e=>$$('.personal-dot').forEach(n=>n.hidden=!e.target.checked))}
let plannerEntries=store.get('k365.entries.'+location.pathname,[]);const plannerOptions=$('#planner-options');
function savePlannerEntries(){store.set('k365.entries.'+location.pathname,plannerEntries)}
function refreshDesignPreviews(){
 for(const section of $$('[data-export-options]')){
  const base=JSON.parse(section.dataset.exportOptions),values={...base,...(plannerOptions?formObject(plannerOptions):{})};
  const settings={type:values.type,month:values.month,paper:$('.export-paper',section).value,orientation:$('.export-orientation',section).value,undated:values.undated||'1',date:values.date||`${values.year}-01-01`,blank_layout:values.blank_layout||'monthly',ruling:values.ruling||'lined'};
  for(const img of $$('[data-preview-design]',section)){
   if(window.K365Free){window.K365Free.preview(img,{...values,...settings,design:img.dataset.previewDesign});continue}
   img.dataset.publicPreview ||= img.getAttribute('src');const url=new URL(img.dataset.publicPreview,location.origin);url.pathname=url.pathname.replace(/\/predogled\/\d{4}\//,'/predogled/'+values.year+'/');
   url.search=new URLSearchParams(settings).toString();if(img.src!==url.href)img.src=url.href;
  }
 }
}
$$('.export-paper,.export-orientation').forEach(el=>el.addEventListener('change',refreshDesignPreviews));
plannerOptions?.addEventListener('change',refreshDesignPreviews);refreshDesignPreviews();
$$('[data-export]').forEach(button=>button.addEventListener('click',async()=>{const section=button.closest('[data-export-options]'),card=button.closest('.design-card'),status=$('.export-status',card);const base=JSON.parse(section.dataset.exportOptions);const options={...base,...(plannerOptions?formObject(plannerOptions):{}),design:button.dataset.export,paper:$('.export-paper',section).value,orientation:$('.export-orientation',section).value};if(plannerOptions)options.entries=plannerEntries;button.disabled=true;say(status,'Datoteko pripravljamo …');try{const response=await api('/izvozi/',{options,format:button.dataset.format});const poll=async()=>{const r=await fetch(response.url);if(!r.ok)throw new Error('Datoteke ni mogoče preveriti.');const job=await r.json();if(job.status==='complete'){status.replaceChildren();const a=document.createElement('a');a.href=job.files[button.dataset.format];a.download=job.filenames?.[button.dataset.format]||'';a.textContent='Datoteka je pripravljena. Prenesi';status.append(a);button.disabled=false;return}if(['failed','expired'].includes(job.status))throw new Error(job.error||'Izdelava ni uspela. Poskusite znova.');say(status,'Izdelava poteka v ozadju. To stran lahko pustite odprto.');setTimeout(()=>poll().catch(error=>{say(status,error.message,true);button.disabled=false}),2000)};await poll()}catch(error){say(status,error.message,true);button.disabled=false}}));
// The live city card boots independently in city_card.js.
let activeCategory='all';function filterCalendar(){const query=($('#event-search')?.value||'').toLocaleLowerCase('sl');const holidays=$('#show-holidays')?.checked!==false,personalVisible=$('#show-personal')?.checked!==false;for(const node of $$('.date-events .event-label')){const category=node.dataset.category||'holidays';const categoryEnabled=$(`[data-category-toggle="${category}"]`)?.checked!==false;node.hidden=!(activeCategory==='all'||category===activeCategory)||!categoryEnabled||(category==='holidays'?!holidays:!personalVisible)||!node.textContent.toLocaleLowerCase('sl').includes(query)}}
const calendarCategory = $('[data-calendar-category]');
const calendarCategoryButtons = $$('.category-chip[data-category]');
function selectCalendarCategory(category) {
  activeCategory = category;
  if (calendarCategory) calendarCategory.value = category;
  for (const button of calendarCategoryButtons) {
    const selected = button.dataset.category === category;
    button.classList.toggle('active', selected);
    button.setAttribute('aria-pressed', String(selected));
  }
  filterCalendar();
}
for (const button of calendarCategoryButtons) {
  button.addEventListener('click', () => selectCalendarCategory(button.dataset.category));
}
if (calendarCategory) {
  calendarCategory.addEventListener('change', () => selectCalendarCategory(calendarCategory.value));
  calendarCategory.disabled = false;
}
$$('[data-category-toggle],#show-holidays,#show-personal,#event-search').forEach(input=>input.addEventListener('input',filterCalendar));
for (const button of $$('[data-add-event]')) {
  button.addEventListener('click', event => {
    const editor = $('#event-editor');
    const title = $('#personal-form')?.elements.title;
    if (!editor || !title || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    editor.open = true;
    title.focus();
  });
}

function renderQuickTasks(){const root=$('#quick-tasks');if(!root||!planner)return;root.replaceChildren();const tasks=personal.events.filter(e=>e.kind==='task'&&e.date===planner.dataset.selectedDate);if(!tasks.length){const empty=document.createElement('p');empty.className='muted';empty.textContent='Kaj želite danes opraviti?';root.append(empty)}for(const task of tasks){const label=document.createElement('label');label.className='check'+(task.done?' task-done':'');const input=document.createElement('input');input.type='checkbox';input.checked=!!task.done;input.addEventListener('change',()=>{task.done=input.checked;savePersonal();renderPersonal()});label.append(input,document.createTextNode(task.title));root.append(label)}}
$('#quick-task-form')?.addEventListener('submit',e=>{e.preventDefault();const input=$('#quick-task-title');personal.events.push({uid:crypto.randomUUID(),date:planner.dataset.selectedDate,title:input.value.trim(),time:'',repeat:'',kind:'task',category:'personal',done:false});savePersonal();input.value='';renderPersonal()});renderQuickTasks();

// The complete gallery and direct downloads also work without JavaScript.
$$('[data-calendar-gallery]').forEach(gallery=>{
 const toolbar=gallery.querySelector('[data-gallery-filters]');if(!toolbar)return;toolbar.hidden=false;
 const buttons=[...gallery.querySelectorAll('[data-gallery-filter]')],cards=[...gallery.querySelectorAll('[data-calendar-design]')];
 buttons.forEach(button=>button.addEventListener('click',()=>{
  const filter=button.dataset.galleryFilter;buttons.forEach(item=>item.setAttribute('aria-pressed',String(item===button)));
  cards.forEach(card=>{card.hidden=filter!=='all'&&card.dataset.colorMode!==filter});
  gallery.querySelector('[data-gallery-count]').textContent=cards.filter(card=>!card.hidden).length+' / '+cards.length+' predlog';
 }));
});

// Expanding context keeps every design available and preserves all form values.
$$('[data-download-workspace]').forEach(workspace=>{
 const button=workspace.querySelector('[data-context-expand]');if(!button)return;
 const content=workspace.querySelector('#gallery-context-content'),mobile=window.matchMedia('(max-width:650px)');
 const alwaysShowCalendar=workspace.querySelector('.calendar-context');
 const syncContext=()=>{content.hidden=mobile.matches&&!workspace.classList.contains('context-expanded')&&!alwaysShowCalendar};
 syncContext();mobile.addEventListener('change',syncContext);
 button.hidden=false;
 button.addEventListener('click',()=>{
  const expanded=workspace.classList.toggle('context-expanded');
  button.setAttribute('aria-expanded',String(expanded));syncContext();
  button.replaceChildren(document.createTextNode(expanded?'Nazaj k galeriji':button.dataset.expandLabel));
  if(!expanded)workspace.scrollIntoView({block:'start',behavior:'auto'});
 });
});

function initDateCalculator(root){
 const form=root.querySelector('[data-date-form]');if(!form)return;
 const tabs=[...root.querySelectorAll('[data-date-mode]')],panes=[...root.querySelectorAll('[data-date-pane]')];
 const result=root.querySelector('[data-date-result]'),summary=result.querySelector('[data-result-summary]'),primary=result.querySelector('[data-result-primary]'),caption=result.querySelector('[data-result-caption]'),note=result.querySelector('[data-result-note]');
 const labels={one:result.querySelector('[data-stat-label="one"]'),two:result.querySelector('[data-stat-label="two"]'),three:result.querySelector('[data-stat-label="three"]'),four:result.querySelector('[data-stat-label="four"]')};
 const stats={one:result.querySelector('[data-stat="one"]'),two:result.querySelector('[data-stat="two"]'),three:result.querySelector('[data-stat="three"]'),four:result.querySelector('[data-stat="four"]')};
 const formatter=new Intl.DateTimeFormat('sl-SI',{day:'numeric',month:'long',year:'numeric',timeZone:'UTC'});
 const weekdayFormatter=new Intl.DateTimeFormat('sl-SI',{weekday:'long',timeZone:'UTC'});
 const numberFormatter=new Intl.NumberFormat('sl-SI',{useGrouping:false,maximumFractionDigits:2});
 const dateInput=(value)=>{const match=/^(\d{4})-(\d{2})-(\d{2})$/.exec(value||'');if(!match||match[1]==='0000')return null;const date=new Date(value+'T00:00:00Z');return date.getUTCFullYear()===+match[1]&&date.getUTCMonth()===+match[2]-1&&date.getUTCDate()===+match[3]?date:null};
 const dateISO=(date)=>date.toISOString().slice(0,10);
 const dayDiff=(a,b)=>Math.round((b-a)/86400000);
 const dateText=(date)=>formatter.format(date);
 const weekday=(date)=>{const value=weekdayFormatter.format(date);return value.charAt(0).toLocaleUpperCase('sl-SI')+value.slice(1)};
 const cardinal=new Intl.PluralRules('sl-SI');
 const plural=(n,forms)=>forms[{one:0,two:1,few:2,other:3}[cardinal.select(n)]];
 const countText=(n,unit)=>numberFormatter.format(n)+' '+plural(n,unit);
 const dayForms=['dan','dneva','dnevi','dni'],weekForms=['teden','tedna','tedni','tednov'],monthForms=['mesec','meseca','meseci','mesecev'],hourForms=['ura','uri','ure','ur'];
 const addMonths=(date,amount)=>{
   const last=new Date(date);
   last.setUTCMonth(date.getUTCMonth()+amount+1,0);
   last.setUTCDate(Math.min(date.getUTCDate(),last.getUTCDate()));
   return last;
 };
 const plusDays=(date,count)=>new Date(date.getTime()+count*86400000);
 const monthBreakdown=(a,b,inclusive)=>{
   const first=a<=b?a:b;
   // Treat the end as exclusive, even for a reversed or one-day interval.
   const limit=plusDays(a<=b?b:a,inclusive?1:0);
   let months=(limit.getUTCFullYear()-first.getUTCFullYear())*12+limit.getUTCMonth()-first.getUTCMonth();
   let anchor=addMonths(first,months);
   if(anchor>limit)anchor=addMonths(first,--months);
   return {months,days:dayDiff(anchor,limit)};
 };
 const setMode=(mode,focus=false)=>{if(!['difference','add','workdays'].includes(mode))mode='difference';form.dataset.mode=mode;form.querySelector('[data-date-tool]').value=mode==='workdays'?'workdays':'date';tabs.forEach(tab=>{const active=tab.dataset.dateMode===mode;tab.setAttribute('aria-selected',String(active));tab.tabIndex=active?0:-1;if(active&&focus)tab.focus()});panes.forEach(pane=>{const active=pane.dataset.datePane===mode;pane.hidden=!active;pane.disabled=!active})};
 const defaultLabels=Object.fromEntries(Object.entries(labels).map(([key,el])=>[key,el.textContent]));
 const setStats=(values,names=defaultLabels)=>{for(const key of Object.keys(stats)){if(names?.[key])labels[key].textContent=names[key];stats[key].textContent=values[key]??'—'}};
 const clearNote=()=>{note.hidden=true;note.textContent='';root.classList.remove('date-tool--error')};
 const showError=(message)=>{root.classList.add('date-tool--error');result.querySelector('[data-result-label]').textContent='PREVERITE VNOS';result.querySelector('[data-result-title]').textContent='Izračun ni uspel';summary.textContent=message;primary.textContent='—';caption.textContent='Popravite vnos in poskusite znova.';setStats({});note.hidden=true};
 const renderDifference=()=>{const from=dateInput(form.querySelector('[data-date-from]').value),to=dateInput(form.querySelector('[data-date-to]').value);if(!from||!to)throw new Error('Vnesite veljavna začetni in končni datum.');const difference=dayDiff(from,to),inclusive=form.querySelector('[data-date-inclusive]').checked,signed=difference+(inclusive?(difference<0?-1:1):0),elapsed=Math.abs(difference),total=Math.abs(signed),weeks=Math.floor(total/7),days=total%7,parts=monthBreakdown(from,to,inclusive);result.querySelector('[data-result-label]').textContent='VAŠ REZULTAT';result.querySelector('[data-result-title]').textContent='Razlika med datumoma';summary.textContent=dateText(from)+' – '+dateText(to)+(inclusive?' · vključena oba mejna dneva':'');primary.textContent=(signed<0?'− ':'')+countText(total,dayForms);caption.textContent=(signed<0?'končni datum je pred začetnim datumom · ':'')+(inclusive?'vključno z obema datumoma':'polni dnevi med datumoma')+' · '+countText(elapsed,dayForms)+' razlike';setStats({one:numberFormatter.format(weeks)+' '+plural(weeks,weekForms)+', '+countText(days,dayForms),two:numberFormatter.format(parts.months)+' '+plural(parts.months,monthForms)+', '+countText(parts.days,dayForms),three:weekday(from),four:weekday(to)});clearNote()};
 const renderShift=()=>{const from=dateInput(form.querySelector('[data-shift-from]').value),amount=form.querySelector('[data-date-delta]').valueAsNumber,unit=form.querySelector('[data-date-unit]').value;if(!from||!Number.isInteger(amount)||Math.abs(amount)>100000)throw new Error('Vnesite veljaven datum in celo število med −100000 in 100000.');let target;if(unit==='months')target=addMonths(from,amount);else target=new Date(from.getTime()+(amount*(unit==='weeks'?7:1))*86400000);if(!Number.isFinite(target.getTime())||target.getUTCFullYear()<1||target.getUTCFullYear()>9999)throw new Error('Izbrani premik je zunaj podprtega razpona.');const unitName=unit==='months'?plural(Math.abs(amount),monthForms):unit==='weeks'?plural(Math.abs(amount),weekForms):plural(Math.abs(amount),dayForms);result.querySelector('[data-result-label]').textContent='VAŠ REZULTAT';result.querySelector('[data-result-title]').textContent='Datum po premiku';summary.textContent=dateText(from)+' '+(amount<0?'−':'＋')+' '+numberFormatter.format(Math.abs(amount))+' '+unitName;primary.textContent=dateText(target);caption.textContent=weekday(target)+' · '+dateISO(target);setStats({one:weekday(target),two:numberFormatter.format(Math.abs(amount))+' '+unitName,three:dateISO(from),four:dateISO(target)},{one:'Dan v tednu',two:'Premik',three:'Izhodišče',four:'Ciljni datum'});clearNote()};
 let calculation=0;
 const renderWorkdays=async(id)=>{const from=dateInput(form.querySelector('[data-work-from]').value),to=dateInput(form.querySelector('[data-work-to]').value);if(!from||!to)throw new Error('Vnesite veljavna začetni in končni datum.');if(from>to)throw new Error('Končni datum ne sme biti pred začetnim datumom.');const payload=formObject(form);payload.tool='workdays';const body=await api(form.action,payload);if(id!==calculation)return;const data=body.workdays;if(!data)throw new Error(body.result||'Podrobnosti izračuna niso na voljo.');result.querySelector('[data-result-label]').textContent='VAŠ REZULTAT';result.querySelector('[data-result-title]').textContent='Delovni dnevi';summary.textContent=dateText(from)+' – '+dateText(to);primary.textContent=countText(data.working_days,['delovni dan','delovna dneva','delovni dnevi','delovnih dni']);caption.textContent=data.working_days?countText(data.hours,hourForms)+' · '+countText(Number(payload.hours),hourForms)+' na delovni dan':'V tem obdobju ni izbranih delovnih dni.';setStats({one:numberFormatter.format(data.calendar_days),two:numberFormatter.format(data.working_days),three:numberFormatter.format(data.hours)+' '+plural(data.hours,hourForms),four:numberFormatter.format((data.excluded_holidays||[]).length)},{one:'Všteti koledarski dnevi',two:'Delovni dnevi',three:'Skupno delovnih ur',four:'Izločeni prazniki'});if(data.excluded_holidays?.length){note.textContent='Izločeni prazniki: '+data.excluded_holidays.map(value=>dateText(dateInput(value))).join(', ');note.hidden=false}else clearNote()};
 const run=async()=>{
   const id=++calculation,mode=form.dataset.mode,button=form.querySelector('[data-date-submit]');
   button.disabled=true;
   try{
     if(mode==='difference')renderDifference();
     else if(mode==='add')renderShift();
     else await renderWorkdays(id);
   }catch(error){
     if(id===calculation)showError(error.message||'Zahteva ni uspela. Poskusite znova.');
   }finally{
     if(id===calculation)button.disabled=false;
   }
 };
 tabs.forEach((tab,index)=>{tab.addEventListener('click',()=>{setMode(tab.dataset.dateMode);run()});tab.addEventListener('keydown',event=>{let target=index;if(event.key==='ArrowRight')target=(index+1)%tabs.length;else if(event.key==='ArrowLeft')target=(index+tabs.length-1)%tabs.length;else if(event.key==='Home')target=0;else if(event.key==='End')target=tabs.length-1;else return;event.preventDefault();setMode(tabs[target].dataset.dateMode,true);run()})});
 root.querySelector('[data-date-swap]').addEventListener('click',()=>{const a=form.querySelector('[data-date-from]'),b=form.querySelector('[data-date-to]'),value=a.value;a.value=b.value;b.value=value;run()});
 root.querySelector('[data-work-swap]').addEventListener('click',()=>{const a=form.querySelector('[data-work-from]'),b=form.querySelector('[data-work-to]'),value=a.value;a.value=b.value;b.value=value;run()});
 root.querySelectorAll('[data-date-preset]').forEach(button=>button.addEventListener('click',()=>{
   const from=dateInput(form.querySelector('[data-date-from]').value);
   if(!from)return showError('Vnesite veljaven začetni datum.');
   const preset=button.dataset.datePreset;
   const next=preset==='year'?addMonths(from,12):plusDays(from,Number(preset));
   const to=plusDays(next,form.querySelector('[data-date-inclusive]').checked?-1:0);
   if(to.getUTCFullYear()>9999)return showError('Datum je zunaj podprtega razpona.');
   form.querySelector('[data-date-to]').value=dateISO(to);
   run();
 }));
 form.addEventListener('submit',event=>{event.preventDefault();run()});
 function addCopyAction(selector, getText, confirmation) {
   const button = root.querySelector(selector);
   const initialText = button.textContent;
   let resetTimer;
   button.addEventListener('click', async () => {
     clearTimeout(resetTimer);
     try {
       await navigator.clipboard.writeText(getText());
       button.textContent = confirmation;
     } catch {
       button.textContent = 'Kopiranje ni uspelo';
     }
     resetTimer = setTimeout(() => { button.textContent = initialText; }, 2400);
   });
 }
 addCopyAction('[data-copy-result]', () => [
   summary.textContent, primary.textContent, caption.textContent,
   ...Object.keys(stats).map(key => labels[key].textContent + ': ' + stats[key].textContent),
   note.hidden ? '' : note.textContent
 ].filter(Boolean).join('\n'), 'Kopirano ✓');
 addCopyAction('[data-copy-link]', () => {
   const url = new URL(location.href);
   const mode = form.dataset.mode;
   const read = selector => form.querySelector(selector);
   url.search = '';
   const params = url.searchParams;
   params.set('calc', mode);
   if (mode === 'difference') {
     params.set('from', read('[data-date-from]').value);
     params.set('to', read('[data-date-to]').value);
     if (read('[data-date-inclusive]').checked) params.set('inclusive', '1');
   } else if (mode === 'add') {
     params.set('from', read('[data-shift-from]').value);
     params.set('delta', read('[data-date-delta]').value);
     params.set('unit', read('[data-date-unit]').value);
   } else {
     const pane = read('[data-date-pane="workdays"]');
     const weekdays = Array.from(pane.querySelectorAll('input[name="weekdays[]"]:checked'), input => input.value);
     params.set('from', read('[data-work-from]').value);
     params.set('to', read('[data-work-to]').value);
     params.set('weekdays', weekdays.join(','));
     params.set('hours', read('[data-work-hours]').value);
     if (pane.querySelector('[name="exclude_holidays"]').checked) params.set('holidays', '1');
     if (!pane.querySelector('[name="include_start"]').checked) params.set('start', '0');
     if (!pane.querySelector('[name="include_end"]').checked) params.set('end', '0');
   }
   return url.toString();
 }, 'Povezava kopirana ✓');
 const params=new URLSearchParams(location.search),mode=params.get('calc');if(mode){setMode(mode);const from=params.get('from'),to=params.get('to');if(mode==='difference'){if(from)form.querySelector('[data-date-from]').value=from;if(to)form.querySelector('[data-date-to]').value=to;form.querySelector('[data-date-inclusive]').checked=params.get('inclusive')==='1'}else if(mode==='add'){if(from)form.querySelector('[data-shift-from]').value=from;if(params.has('delta'))form.querySelector('[data-date-delta]').value=params.get('delta');if(['days','weeks','months'].includes(params.get('unit')))form.querySelector('[data-date-unit]').value=params.get('unit')}else if(mode==='workdays'){if(from)form.querySelector('[data-work-from]').value=from;if(to)form.querySelector('[data-work-to]').value=to;if(params.has('weekdays')){const chosen=params.get('weekdays').split(',');form.querySelectorAll('[data-date-pane="workdays"] input[name="weekdays[]"]').forEach(input=>input.checked=chosen.includes(input.value))}if(params.has('hours'))form.querySelector('[data-work-hours]').value=params.get('hours');form.querySelector('[data-date-pane="workdays"] input[name="exclude_holidays"]').checked=params.get('holidays')==='1';form.querySelector('[data-date-pane="workdays"] input[name="include_start"]').checked=params.get('start')!=='0';form.querySelector('[data-date-pane="workdays"] input[name="include_end"]').checked=params.get('end')!=='0'}}
 setMode(mode||'difference');run();
}
$$('[data-date-calculator]').forEach(initDateCalculator);
