(() => {
  // Standalone result labels follow Slovene cardinal forms, including 101/102.
  const cardinal = new Intl.PluralRules('sl-SI');
  const workdayLabel = value => ({one:'delovni dan',two:'delovna dneva',few:'delovni dnevi',other:'delovnih dni'})[cardinal.select(value)];
  const dayLabel = value => ({one:'dan',two:'dneva',few:'dnevi',other:'dni'})[cardinal.select(value)];
  const hourText = new Intl.NumberFormat('sl-SI', {useGrouping:false,style:'unit',unit:'hour',unitDisplay:'long',maximumFractionDigits:2});
  const calculator = document.querySelector('[data-workday-calculator]');
  if (calculator) {
    const tabs = [...calculator.querySelectorAll('[data-wdc-mode]')];
    const panels = [...calculator.querySelectorAll('[data-wdc-panel]')];
    const result = calculator.querySelector('[data-wdc-result]');
    const status = calculator.querySelector('[data-wdc-status]');
    const number = new Intl.NumberFormat('sl-SI', {useGrouping:false, maximumFractionDigits: 2 });
    const dateFormat = new Intl.DateTimeFormat('sl-SI', { day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC' });
    const weekdayFormat = new Intl.DateTimeFormat('sl-SI', { weekday: 'long', timeZone: 'UTC' });
    const parseDate = (value) => {
      const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value || '');
      if (!match) return null;
      const date = new Date(Date.UTC(Number(match[1]), Number(match[2]) - 1, Number(match[3])));
      return date.getUTCFullYear() === Number(match[1]) && date.getUTCMonth() === Number(match[2]) - 1 && date.getUTCDate() === Number(match[3]) ? date : null;
    };
    const dateISO = (date) => date.toISOString().slice(0, 10);
    const dateText = (value) => {
      const date = parseDate(value);
      return date ? dateFormat.format(date) : value;
    };
    const weekdayText = (value) => {
      const date = parseDate(value);
      if (!date) return '';
      const weekday = weekdayFormat.format(date);
      return weekday.charAt(0).toLocaleUpperCase('sl-SI') + weekday.slice(1);
    };
    const showStatus = (message, error = false) => {
      status.textContent = message;
      status.setAttribute('role', error ? 'alert' : 'status');
      result.classList.toggle('wdc-result--error', error);
    };
    const copy = calculator.querySelector('[data-wdc-copy]');
    let revision = 0;
    const clearResult = () => {
      revision += 1;
      const shift = calculator.dataset.wdcActive === 'shift';
      copy.disabled = true;
      result.removeAttribute('aria-busy');
      calculator.querySelectorAll('[data-wdc-form] [type="submit"]').forEach(button => { button.disabled = false; });
      result.querySelector('[data-wdc-title]').textContent = shift ? 'Datum po delovnih dneh' : 'Pregled vašega obdobja';
      result.querySelector('[data-wdc-summary]').textContent = shift ? 'Izberite začetni datum in število delovnih dni.' : 'Vnesite datuma in urnik, nato izberite »Izračunaj obdobje«.';
      result.querySelector('[data-wdc-primary]').textContent = '…';
      result.querySelector('[data-wdc-caption]').textContent = shift ? 'ciljni datum' : 'delovnih dni';
      result.querySelector('[data-wdc-label="calendar"]').textContent = shift ? 'Koledarski premik' : 'Koledarski dnevi';
      result.querySelector('[data-wdc-label="hours"]').textContent = shift ? 'Delovnih dni' : 'Skupaj ur';
      result.querySelectorAll('[data-wdc-stat]').forEach(field => { field.textContent = '…'; });
      result.querySelector('[data-wdc-detail]').textContent = 'Ko je izračun pripravljen, lahko kopirate tudi podrobnosti.';
      showStatus('');
    };
    const activate = (mode, focus = false) => {
      const selected = mode === 'shift' ? 'shift' : 'range';
      const changed = calculator.dataset.wdcActive !== selected;
      calculator.dataset.wdcActive = selected;
      tabs.forEach((tab) => {
        const active = tab.dataset.wdcMode === selected;
        tab.setAttribute('aria-selected', String(active));
        tab.tabIndex = active ? 0 : -1;
        if (active && focus) tab.focus();
      });
      panels.forEach((panel) => { panel.hidden = panel.dataset.wdcPanel !== selected; });
      if (changed) clearResult();
    };
    const renderRange = (data, { from, to }) => {
      const holidays = data.excluded_holidays || [];
      result.querySelector('[data-wdc-title]').textContent = 'Delovni dnevi v obdobju';
      result.querySelector('[data-wdc-summary]').textContent = `${dateText(from)} – ${dateText(to)}`;
      result.querySelector('[data-wdc-primary]').textContent = number.format(data.working_days);
      result.querySelector('[data-wdc-caption]').textContent = workdayLabel(data.working_days);
      result.querySelector('[data-wdc-label="calendar"]').textContent = 'Všteti koledarski dnevi';
      result.querySelector('[data-wdc-stat="calendar"]').textContent = number.format(data.calendar_days);
      result.querySelector('[data-wdc-label="hours"]').textContent = 'Skupaj delovnih ur';
      result.querySelector('[data-wdc-stat="hours"]').textContent = hourText.format(data.hours);
      result.querySelector('[data-wdc-label="holidays"]').textContent = 'Izločeni prazniki';
      result.querySelector('[data-wdc-stat="holidays"]').textContent = number.format(holidays.length);
      result.querySelector('[data-wdc-detail]').textContent = holidays.length ? `Izločeni prazniki na izbrane delovne dni: ${holidays.map(dateText).join(', ')}.` : 'V izbranem obdobju ni bilo izločenih dela prostih praznikov.';
    };
    const renderShift = (data, { from, delta }) => {
      const distance = Number(delta);
      const shifted = data.target_date;
      result.querySelector('[data-wdc-title]').textContent = 'Datum po delovnih dneh';
      result.querySelector('[data-wdc-summary]').textContent = `Premik: ${number.format(distance)} ${workdayLabel(distance)} · Izhodišče: ${dateText(from)}`;
      result.querySelector('[data-wdc-primary]').textContent = dateText(shifted);
      result.querySelector('[data-wdc-caption]').textContent = `${weekdayText(shifted)} · ${shifted}`;
      result.querySelector('[data-wdc-label="calendar"]').textContent = 'Koledarski premik';
      result.querySelector('[data-wdc-stat="calendar"]').textContent = `${number.format(data.calendar_days)} ${dayLabel(data.calendar_days)}`;
      result.querySelector('[data-wdc-label="hours"]').textContent = 'Delovnih dni';
      result.querySelector('[data-wdc-stat="hours"]').textContent = number.format(data.working_days);
      result.querySelector('[data-wdc-label="holidays"]').textContent = 'Izločeni prazniki';
      result.querySelector('[data-wdc-stat="holidays"]').textContent = number.format((data.excluded_holidays || []).length);
      const holidays = data.excluded_holidays || [];
      const countedFrom = distance === 0 ? 'Pri premiku za 0 dni ostane datum nespremenjen.' :
        `Izhodiščni datum ni vštet. Štetje se začne ${distance < 0 ? 'prejšnji' : 'naslednji'} koledarski dan.`;
      result.querySelector('[data-wdc-detail]').textContent = holidays.length ? `${countedFrom} Preskočeni prazniki: ${holidays.map(dateText).join(', ')}.` : countedFrom;
    };
    const validSchedule = (form) => {
      if (!form.reportValidity()) return false;
      if (!form.querySelector('input[name="weekdays[]"]:checked')) {
        showStatus('Izberite vsaj en delovni dan.', true);
        return false;
      }
      if (form.elements.to && form.elements.from.value > form.elements.to.value) {
        showStatus('Končni datum ne sme biti pred začetnim datumom.', true);
        return false;
      }
      return true;
    };
    const postCalculation = async (form) => {
      if (!validSchedule(form)) return;
      const attempt = ++revision;
      copy.disabled = true;
      const submit = form.querySelector('[type="submit"]');
      submit.disabled = true;
      result.setAttribute('aria-busy', 'true');
      showStatus('Računam po izbranih pravilih …');
      try {
        const payload = {};
        for (const [key, value] of new FormData(form)) {
          if (key === 'authenticity_token') continue;
          if (key.endsWith('[]')) (payload[key.slice(0, -2)] ||= []).push(value);
          else payload[key] = value;
        }
        const token = document.querySelector('meta[name="csrf-token"]')?.content;
        const response = await fetch(form.action, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', Accept: 'application/json', ...(token ? { 'X-CSRF-Token': token } : {}) },
          body: JSON.stringify(payload),
        });
        const body = await response.json();
        if (revision !== attempt) return;
        if (!response.ok) throw new Error(body.error || 'Izračun ni uspel. Preverite datume in poskusite znova.');
        if (payload.tool === 'workdays') renderRange(body.workdays, payload);
        else if (body.workday_shift) renderShift(body.workday_shift, payload);
        else throw new Error('Podrobnosti izračuna niso na voljo.');
        copy.disabled = false;
        showStatus('Izračun je pripravljen.');
      } catch (error) {
        if (revision === attempt) showStatus(error.message || 'Povezava ni uspela. Poskusite znova.', true);
      } finally {
        if (revision === attempt) {
          submit.disabled = false;
          result.removeAttribute('aria-busy');
        }
      }
    };
    tabs.forEach((tab, index) => {
      tab.addEventListener('click', () => activate(tab.dataset.wdcMode));
      tab.addEventListener('keydown', (event) => {
        let target = index;
        if (event.key === 'ArrowRight') target = (index + 1) % tabs.length;
        else if (event.key === 'ArrowLeft') target = (index + tabs.length - 1) % tabs.length;
        else if (event.key === 'Home') target = 0;
        else if (event.key === 'End') target = tabs.length - 1;
        else return;
        event.preventDefault();
        activate(tabs[target].dataset.wdcMode, true);
      });
    });
    calculator.querySelectorAll('[data-wdc-form]').forEach((form) => {
      form.addEventListener('input', clearResult);
      form.addEventListener('submit', (event) => {
        event.preventDefault();
        postCalculation(form);
      });
    });
    calculator.querySelectorAll('[data-wdc-preset]').forEach((button) => button.addEventListener('click', () => {
      const form = calculator.querySelector('[data-wdc-form="range"]');
      const fromInput = form.elements.from;
      const toInput = form.elements.to;
      const start = parseDate(fromInput.value);
      if (!start) return;
      let days = { week: 6, month: 29, quarter: 89, year: 0 }[button.dataset.wdcPreset];
      let first = start;
      let last = new Date(Date.UTC(start.getUTCFullYear(), start.getUTCMonth(), start.getUTCDate() + days));
      if (button.dataset.wdcPreset === 'year') {
        first = new Date(Date.UTC(start.getUTCFullYear(), 0, 1));
        last = new Date(Date.UTC(start.getUTCFullYear(), 11, 31));
      }
      const minimum = parseDate(fromInput.min);
      const maximum = parseDate(toInput.max);
      if (first < minimum) first = minimum;
      if (last > maximum) last = maximum;
      fromInput.value = dateISO(first);
      toInput.value = dateISO(last);
      clearResult();
    }));
    copy.addEventListener('click', async () => {
      const attempt = revision;
      const details = [...result.querySelectorAll('[data-wdc-stat]')].map(field =>
        `${result.querySelector(`[data-wdc-label="${field.dataset.wdcStat}"]`).textContent}: ${field.textContent}`);
      const content = [
        result.querySelector('[data-wdc-title]').textContent, result.querySelector('[data-wdc-summary]').textContent,
        `${result.querySelector('[data-wdc-primary]').textContent} ${result.querySelector('[data-wdc-caption]').textContent}`,
        ...details, result.querySelector('[data-wdc-detail]').textContent,
      ].filter(Boolean).join('\n');
      try {
        if (navigator.clipboard?.writeText) await navigator.clipboard.writeText(content);
        else {
          const input = document.createElement('textarea'); input.value = content; input.style.position = 'fixed'; input.style.opacity = '0'; document.body.append(input); input.select();
          const copied = document.execCommand('copy'); input.remove(); if (!copied) throw new Error('copy');
        }
        if (revision === attempt) showStatus('Rezultat je kopiran.');
      } catch { showStatus('Kopiranje ni uspelo. Označite rezultat in ga kopirajte ročno.', true); }
    });
    calculator.querySelector('[data-wdc-share]').addEventListener('click', async () => {
      const mode = calculator.dataset.wdcActive || 'range';
      const form = calculator.querySelector(`[data-wdc-form="${mode}"]`);
      if (!validSchedule(form)) return;
      const url = new URL(location.href);
      url.search = '';
      url.searchParams.set('mode', mode);
      const values = new FormData(form);
      for (const key of ['from', 'to', 'delta', 'hours']) if (values.has(key)) url.searchParams.set(key, values.get(key));
      const days = [...form.querySelectorAll('input[name="weekdays[]"]:checked')].map((input) => input.value);
      if (days.length) url.searchParams.set('weekdays', days.join(','));
      url.searchParams.set('holidays', form.querySelector('input[name="exclude_holidays"]')?.checked ? '1' : '0');
      if (mode === 'range') {
        url.searchParams.set('start', form.querySelector('input[name="include_start"]')?.checked ? '1' : '0');
        url.searchParams.set('end', form.querySelector('input[name="include_end"]')?.checked ? '1' : '0');
      }
      try {
        if (navigator.clipboard?.writeText) await navigator.clipboard.writeText(url.href);
        else {
          const input = document.createElement('textarea'); input.value = url.href; input.style.position = 'fixed'; input.style.opacity = '0'; document.body.append(input); input.select();
          const copied = document.execCommand('copy'); input.remove(); if (!copied) throw new Error('copy');
        }
        showStatus('Povezava do vašega izračuna je kopirana.');
      } catch { showStatus('Povezave ni bilo mogoče kopirati.', true); }
    });
    const params = new URLSearchParams(location.search);
    const mode = params.get('mode') === 'shift' ? 'shift' : 'range';
    const form = calculator.querySelector(`[data-wdc-form="${mode}"]`);
    for (const key of ['from', 'to', 'delta', 'hours']) if (params.has(key) && form.elements[key]) form.elements[key].value = params.get(key);
    if (params.has('weekdays')) {
      const selected = params.get('weekdays').split(',');
      form.querySelectorAll('input[name="weekdays[]"]').forEach((input) => { input.checked = selected.includes(input.value); });
    }
    if (form.elements.exclude_holidays && params.has('holidays')) form.elements.exclude_holidays.checked = params.get('holidays') === '1';
    if (form.elements.include_start) form.elements.include_start.checked = params.get('start') !== '0';
    if (form.elements.include_end) form.elements.include_end.checked = params.get('end') !== '0';
    copy.disabled = true;
    activate(mode);
    if (params.has('from') && params.has(mode === 'shift' ? 'delta' : 'to') && form.checkValidity()) {
      postCalculation(form);
    }
  }


  const fmt = new Intl.NumberFormat('sl-SI', {useGrouping:false, maximumFractionDigits: 2});
  const validShift = value => value !== '' && Number(value) >= 0 && Number(value) <= 24 && Number.isInteger(Number(value) * 4);
  const initial = new URLSearchParams(location.search);
  const readPattern = (dayInputs, daily, exclude) => {
    const days = initial.get('weekdays') || '';
    if (/^[1-7](?:,[1-7]){0,6}$/.test(days)) {
      const set = new Set(days.split(','));
      dayInputs.forEach(input => { input.checked = set.has(input.value); });
    }
    const time = initial.get('hours') || '';
    if (/^\d{1,2}(?:\.\d{1,2})?$/.test(time) && validShift(time)) daily.value = String(Number(time));
    if (initial.get('holidays') === '0') exclude.checked = false;
  };
  const scheduleLinks = Array.from(document.querySelectorAll('[data-work-link]'), link =>
    [link, link.getAttribute('href')]);
  function applyPattern(url, weekdays, hours, exclude) {
    url.searchParams.set('weekdays', [...weekdays].join(','));
    url.searchParams.set('hours', String(hours));
    url.searchParams.set('holidays', exclude ? '1' : '0');
    return url.pathname + url.search + url.hash;
  }
  function carryPattern(weekdays, hours, exclude) {
    const standard = [...weekdays].join(',') === '1,2,3,4,5' && hours === 8 && exclude;
    scheduleLinks.forEach(([link, href]) => {
      link.setAttribute('href', standard ? href : applyPattern(new URL(href, location.href), weekdays, hours, exclude));
    });
    if (!/^https?:$/.test(location.protocol) || !scheduleLinks.length) return;
    const url = new URL(location.href);
    if (standard) {
      for (const p of ['weekdays', 'hours', 'holidays']) url.searchParams.delete(p);
    } else {
      applyPattern(url, weekdays, hours, exclude);
    }
    if (url.href !== location.href) {
      try { history.replaceState(history.state, '', url); } catch { /* Private session may restrict history. */ }
    }
  }

  const period = document.querySelector('[data-work-month]');
  if (period) {
    const find = selector => period.querySelector(selector);
    const dateRows = JSON.parse(period.dataset.days);
    const daily = find('[data-period-daily]');
    const skip = find('[data-period-skip]');
    const inputs = [...period.querySelectorAll('[data-period-day]')];
    const fields = find('.work-month-schedule');
    const button = find('[data-period-save]');
    const notice = find('[data-period-notice]');
    const error = find('#period-error');
    const calculatorLink = find('[data-period-calculator]');
    const baseLink = calculatorLink.getAttribute('href');
    const dayLabels = inputs.map(input => input.getAttribute('aria-label'));
    const dayShort = inputs.map(input => input.parentElement.textContent.trim());
    let csv;
    function updateMonth() {
      const weekdays = new Set(inputs.filter(input => input.checked).map(input => Number(input.value)));
      const hours = Number(daily.value);
      const valid = validShift(daily.value);
      const problem = !weekdays.size ? 'Izberite vsaj en delovni dan.' :
        !valid ? 'Vpišite število ur od 0 do 24 v korakih po četrt ure.' : '';
      daily.setAttribute('aria-invalid', String(!valid));
      error.textContent = problem ? problem + ' Zgoraj je zadnji veljavni izračun.' : '';
      error.hidden = !problem;
      button.disabled = Boolean(problem);
      calculatorLink.hidden = Boolean(problem);
      notice.hidden = true;
      if (problem) return;
      let count = 0;
      const excluded = [];
      const entries = ['Datum;Dan;Teden ISO;Vrsta dneva;Ure'];
      for (const [date, day, isoYear, week, holiday] of dateRows) {
        const planned = weekdays.has(day);
        const working = planned && !(skip.checked && holiday);
        if (working) count++;
        if (planned && !working) excluded.push(date);
        let label = working ? 'Delovni dan' : 'Prosti dan po urniku';
        if (holiday) label = working ? 'Delo na dela prost dan' : planned ? 'Dela prost dan po zakonu' : 'Prost po urniku in zakonu';
        entries.push([date, dayLabels[day - 1], `${isoYear}-W${String(week).padStart(2, '0')}`, label, fmt.format(working ? hours : 0)].join(';'));
      }
      csv = '\uFEFF' + entries.join('\r\n') + '\r\n';
      const schedule = [...weekdays].join(',') === '1,2,3,4,5' ? 'Od ponedeljka do petka' :
        [...weekdays].map(day => dayShort[day - 1]).join(', ');
      find('[data-period-count]').textContent = `${count} ${workdayLabel(count)}`;
      find('[data-period-hours]').textContent = hourText.format(count * hours);
      find('[data-period-schedule]').textContent = `${schedule}, ${fmt.format(hours)} h na dan.`;
      find('[data-period-excluded]').textContent = !skip.checked ? 'Zakonsko dela prosti dnevi se štejejo po vašem urniku.' :
        excluded.length ? 'Odšteti datumi: ' + excluded.map(date => {
          const [, m, d] = date.split('-');
          return `${Number(d)}.${Number(m)}.`;
        }).join(', ') : 'Noben praznik ne skrajša izbranega urnika.';
      calculatorLink.setAttribute('href', applyPattern(new URL(baseLink, location.href), weekdays, hours, skip.checked));
      carryPattern(weekdays, hours, skip.checked);
    }
    readPattern(inputs, daily, skip);
    inputs.forEach(input => input.addEventListener('change', updateMonth));
    skip.addEventListener('change', updateMonth);
    daily.addEventListener('input', updateMonth);
    find('[data-period-reset]').addEventListener('click', () => {
      inputs.forEach(input => { input.checked = Number(input.value) <= 5; });
      daily.value = '8';
      skip.checked = true;
      updateMonth();
    });
    button.addEventListener('click', () => {
      if (!csv || button.disabled) return;
      try {
        globalThis.Calendar365Downloads.save(csv, 'delovni-dnevi-' + dateRows[0][0].slice(0,7) + '.csv', 'text/csv;charset=utf-8');
        notice.textContent = 'V preglednici je za vsak datum navedeno število ur po izbranem urniku.';
      } catch {
        notice.textContent = 'Datoteke ni bilo mogoče pripraviti. Preverite povezavo in poskusite znova.';
      }
      notice.hidden = false;
    });
    updateMonth();
    fields.hidden = false;
    button.hidden = false;
  }

  const dashboard = document.querySelector('[data-workdays-dashboard]');
  if (!dashboard) return;

  const controls = dashboard.querySelector('[data-workdays-controls]');
  const hoursInput = controls.querySelector('[data-workdays-hours]');
  const excludeInput = controls.querySelector('[data-workdays-exclude]');
  const hoursError = controls.querySelector('[data-workdays-error]');
  const weekdayInputs = [...controls.querySelectorAll('.workdays-weekdays input')];
  const cards = [...dashboard.querySelectorAll('[data-workdays-card]')];
  const year = Number(dashboard.dataset.year);
  const formatter = new Intl.NumberFormat('sl-SI', {useGrouping:false, maximumFractionDigits: 2 });


  const update = () => {
    const hours = Number(hoursInput.value);
    const validHours = validShift(hoursInput.value);
    if (!validHours) {
      hoursInput.setAttribute('aria-invalid', 'true');
      hoursInput.setCustomValidity('Vnesite od 0 do 24 ur v korakih po četrt ure.');
      hoursError.textContent = 'Vnesite vrednost od 0 do 24 ur v korakih po 0,25.';
      hoursError.hidden = false;
      return;
    }
    hoursInput.removeAttribute('aria-invalid');
    hoursInput.setCustomValidity('');
    hoursError.textContent = '';
    hoursError.hidden = true;

    const weekdays = new Set(weekdayInputs.filter((input) => input.checked).map((input) => Number(input.value)));
    const dayMessage = dashboard.querySelector('[data-workday-validation]');
    if (dayMessage) {
      dayMessage.hidden = weekdays.size > 0;
      dayMessage.textContent = weekdays.size ? '' : 'Izberite vsaj en delovni dan. Prikazan je zadnji veljavni izračun.';
    }
    if (!weekdays.size) return;
    const excludesHolidays = excludeInput.checked;
    carryPattern(weekdays, hours, excludesHolidays);
    let annualDays = 0;
    let annualHours = 0;
    let annualHolidays = 0;
    const monthValues = [];

    cards.forEach((card) => {
      const month = Number(card.dataset.month);
      const holidays = new Set(JSON.parse(card.dataset.holidays));
      const lastDay = new Date(Date.UTC(year, month, 0)).getUTCDate();
      let monthDays = 0;
      let monthHolidays = 0;
      for (let day = 1; day <= lastDay; day += 1) {
        const date = new Date(Date.UTC(year, month - 1, day));
        const weekday = ((date.getUTCDay() + 6) % 7) + 1;
        const dateString = `${year}-${String(month).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
        if (!weekdays.has(weekday)) continue;
        if (excludesHolidays && holidays.has(dateString)) {
          monthHolidays += 1;
          continue;
        }
        monthDays += 1;
      }

      const monthHours = monthDays * hours;
      monthValues.push({ card, monthDays, monthHours, monthHolidays });
      annualDays += monthDays;
      annualHours += monthHours;
      annualHolidays += monthHolidays;
    });

    const peakDays = Math.max(...monthValues.map((item) => item.monthDays), 1);
    monthValues.forEach(({ card, monthDays, monthHours, monthHolidays }) => {
      card.querySelector('[data-month-days]').textContent = formatter.format(monthDays);
      card.querySelector('[data-month-day-label]').textContent = workdayLabel(monthDays);
      card.querySelector('[data-month-hours]').textContent = formatter.format(monthHours);
      card.querySelector('[data-month-holidays]').textContent = formatter.format(monthHolidays);
      card.style.setProperty('--month-progress', `${Math.round((monthDays / peakDays) * 100)}%`);
      // Visible totals already form the link name and update with the controls.
      card.removeAttribute('aria-label');
    });

    dashboard.querySelector('[data-year-days]').textContent = formatter.format(annualDays);
    dashboard.querySelector('[data-year-days-label]').textContent = `${workdayLabel(annualDays)} v letu`;
    dashboard.querySelector('[data-year-hours]').textContent = formatter.format(annualHours);
    const dailyHours = dashboard.querySelector('[data-daily-hours-summary]');
    if (dailyHours) dailyHours.textContent = `Dnevni obseg: ${formatter.format(hours)} h`;
    dashboard.querySelector('[data-year-holidays]').textContent = formatter.format(annualHolidays);
  };

  readPattern(weekdayInputs, hoursInput, excludeInput);
  weekdayInputs.forEach((input) => input.addEventListener('change', update));
  excludeInput.addEventListener('change', update);
  hoursInput.addEventListener('input', update);
  controls.querySelector('[data-workdays-reset]').addEventListener('click', () => {
    weekdayInputs.forEach((input) => { input.checked = Number(input.value) <= 5; });
    hoursInput.value = '8';
    hoursInput.setCustomValidity('');
    excludeInput.checked = true;
    update();
  });

  update();
})();
