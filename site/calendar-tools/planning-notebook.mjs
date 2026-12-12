// Page-specific comparisons. No cookies, analytics events or saved inputs.
function paint(sheet, rows) {
  const list = sheet.querySelector('.planning-results')
  list.replaceChildren(...rows.map(([key, value]) => {
    const row = document.createElement('div')
    const dt = document.createElement('dt')
    const dd = document.createElement('dd')
    dt.textContent = key
    dd.textContent = value
    row.append(dt, dd)
    return row
  }))
}

export function capacity(days, shift, absent) {
  if (![days, shift, absent].every(Number.isInteger) || days < 1 || shift < 1 || absent < 0 || absent > days) {
    return [['Preverite odsotnost', 'Dovoljene vrednosti so cela števila od 0 do ' + days + '.']]
  }
  const duration = m => Math.floor(m / 60) + ' h ' + String(m % 60).padStart(2, '0') + ' min'
  return [
    ['Po koledarju', days + ' × ' + duration(shift)],
    ['Preostali dnevi', days + ' − ' + absent + ' = ' + (days - absent)],
    ['Čas za projekt', duration((days - absent) * shift)]
  ]
}

function download(text, name, type) {
  const file = URL.createObjectURL(new Blob(['\ufeff', text], {type}))
  const link = document.createElement('a')
  link.href = file
  link.download = name
  document.body.append(link)
  link.click()
  link.remove()
  setTimeout(() => URL.revokeObjectURL(file), 30000)
}

function activate(sheet) {
  const compare = sheet.querySelector('[data-notebook-compare]')
  const input = sheet.querySelector('[data-notebook-absent]')
  const save = sheet.querySelector('[data-visit-save]')
  if (compare) {
    const exportDates = sheet.querySelector('[data-meetings-save]')
    if (exportDates) {
      exportDates.addEventListener('click', () => {
        const selected = compare.selectedOptions[0]
        const dates = selected.dataset.sessions.split(',')
        if (!dates.every(value => /^\d{4}-\d{2}-\d{2}$/.test(value))) return
        const rows = ['Datum;Dan;Ura;Prostor;Opombe', ...dates.map(date => date + ';' + selected.textContent + ';;;')]
        download(rows.join('\r\n'), 'srecanja-' + dates[0] + '.csv', 'text/csv;charset=utf-8')
      })
      exportDates.hidden = false
    }
    const update = () => {
      const { rows, trip } = compare.selectedOptions[0].dataset
      paint(sheet, JSON.parse(rows))
      if (trip?.startsWith('/nacrtovalnik-dopusta/?')) sheet.querySelector('.planning-next').href = trip
    }
    compare.addEventListener('change', update)
    update()
    sheet.querySelector('.planning-static').hidden = true
    compare.closest('.planning-controls').hidden = false
  }
  if (input) {
    const controls = input.closest('[data-available]')
    const shift = controls.querySelector('[data-notebook-shift]')
    const update = () => {
      const days = Number(controls.dataset.available)
      const absent = input.valueAsNumber
      const next = sheet.querySelector('.planning-next')
      const target = new URL(next.href)
      target.searchParams.set('hours', String(Number(shift.value) / 60))
      next.href = target.href
      input.setAttribute('aria-invalid', String(!input.validity.valid))
      paint(sheet, capacity(days, Number(shift.value), absent))
    }
    input.addEventListener('input', update)
    shift.addEventListener('change', update)
    update()
    controls.hidden = false
  }
  if (save) {
    save.addEventListener('click', () => {
      const {visitTitle, visitVenue, visitSource} = save.parentElement.dataset
      const tasks = Array.from(sheet.querySelectorAll('.planning-check'), label =>
        (label.querySelector('input').checked ? '[x] ' : '[ ] ') + label.textContent.trim())
      const text = [visitTitle, visitVenue, visitSource, '', sheet.querySelector('.planning-copy p').textContent,
        '', ...tasks, '', 'Datum in ura:', 'Zbirno mesto:', '', location.origin + location.pathname].join('\r\n')
      download(text, 'obisk-' + location.pathname.split('/').filter(Boolean).pop() + '.txt', 'text/plain;charset=utf-8')
    })
    save.hidden = false
  }
}
if (typeof document !== 'undefined') {
  const mounted = new WeakSet()
  const refresh = () => document.querySelectorAll('[data-fieldwork]').forEach(sheet => {
    if (mounted.has(sheet)) return
    activate(sheet)
    mounted.add(sheet)
  })
  refresh()
  document.addEventListener('k365:calendar-content-ready', refresh)
}
