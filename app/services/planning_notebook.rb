# One decision a visitor can make with this page's data. Keep the first
# calculation readable without JS. The browser changes only the selected case.
class PlanningNotebook
  MONTHS = CalendarEngine::MONTHS
  DAYS = CalendarEngine::DAYS
  YEAR = CalendarEngine::YEARS.first
  MONTH_GEN = %w[januarja februarja marca aprila maja junija julija avgusta septembra oktobra novembra decembra].freeze
  WORK_WEEK = (1..5).to_a.freeze

  def self.read_rows(file)
    records = {}
    Rails.root.join("data/editorial/#{file}.psv").each_line(chomp: true) do |line|
      next if line.empty?
      key, *values = line.split('|', -1)
      raise ArgumentError, "Invalid plan #{file}/#{key}" unless values.size == 4 && values.none?(&:blank?) && !records.key?(key)
      records[key] = values.freeze
    end
    records.freeze
  end

  def self.visits = (@visits ||= read_rows('festival-visits'))
  def self.days = (@days ||= read_rows('day-plans'))
  def self.examples = (@examples ||= read_rows('worked-examples'))

  def self.annual_cases = (@annual_cases ||= read_rows('annual-applications'))
  def self.annual_case(path) = annual_cases[path.delete_prefix('/').delete_suffix('/')]

  def self.period(year, month)
    @periods ||= read_rows('monthly-applications').transform_values do |selection, calendar, work, moon|
      raise ArgumentError, 'Expected weekdays for meetings and the Moon' unless selection.match?(/\A[1-7],[1-7]\z/)
      meeting, sky = selection.split(',').map { |value| value.to_i - 1 }
      { meeting:, sky:, calendar:, work:, moon: }.freeze
    end.freeze
    @periods.fetch(format('%04d-%02d', year, month || 0))
  end

  def self.for(path)
    key = path.delete_prefix('/').delete_suffix('/')
    group, slug, month = key.split('/')
    if group == 'festivali' && slug
      title, lead, *checks = visits.fetch(slug)
      return { kind: 'visit', title:, lead:, checks:, link: '#termini', action: 'Preverite kraj in objavljene termine' }
    end
    if %w[prazniki pomembni-dnevi letni-casi].include?(group) && days.key?(slug)
      return example(days.fetch(slug), 'day')
    end
    return example(examples.fetch(key), 'example') if examples.key?(key)
    return breaks(YEAR) if path == '/'
    return sun(slug) if group == 'soncni-vzhod-in-zahod' && slug && SunEngine.city?(slug)
    if group == 'pomembni-dnevi' && MONTHS.include?(slug)
      return occasions(MONTHS.index(slug) + 1)
    end
    return unless slug&.match?(/\A(?:202[6-9]|2030)\z/)
    year = Integer(slug)
    index = MONTHS.index(month)&.succ
    return if month && !index
    first = Date.new(year, index || 1, 1)
    last = Date.new(year, index || 12, -1)
    label = index ? "#{MONTHS[index-1].capitalize} #{year}" : year.to_s
    case group
    when 'koledar' then meetings(first, last, label, index)
    when 'delovni-dnevi' then capacity(first, last, label)
    when 'podaljsani-vikendi' then breaks(year, season: true)
    when 'prazniki' then holidays(first, last)
    when 'pomembni-dnevi' then moving_days(year)
    when 'tedenski-koledar' then iso_weeks(year)
    when 'lunin-koledar' then moon(first, last, label, index)
    end
  end

  def self.example(values, kind)
    title, lead, link, action = values
    { kind:, title:, lead:, link:, action: }
  end

  def self.short(day) = "#{day.day}.#{day.month}."
  def self.named(day) = "#{day.day}. #{MONTH_GEN.fetch(day.month-1)}"
  def self.weekday(day) = DAYS.fetch(day.cwday - 1)
  def self.full(day) = "#{weekday(day)}, #{named(day)}"
  def self.duration(minutes) = "#{minutes.div(60)} h #{format('%02d', minutes % 60)} min"
  def self.clock(minutes) = format('%02d.%02d', minutes.div(60), minutes % 60)
  def self.date_list(dates) = dates.map { |day| short(day) }.join(', ').presence || 'Brez izjem'

  def self.meetings(first, last, label, monthly)
    holidays = CalendarEngine.work_free_dates(first, last)
    note = period(first.year, monthly)
    sessions = []
    options = (first..last).group_by(&:cwday).sort.map do |number, dates|
      available = dates - holidays
      excluded = dates & holidays
      sessions << available.map(&:iso8601)
      detail = if monthly
        ['Datumi srečanj', date_list(available)]
      else
        groups = available.group_by(&:month)
        peak = groups.values.map(&:length).max
        names = groups.select { |_m, days| days.size == peak }.keys.map { |m| MONTHS[m - 1] }
        ["Največ terminov v mesecu (#{peak})", names.join(', ')]
      end
      [DAYS[number-1].capitalize, [
        ['Možni termini po izločitvi prostih dni', "#{available.length} od #{dates.size}"], detail,
        ['Izpuščeni dela prosti dnevi', date_list(excluded)]
      ]]
    end
    { kind: 'meetings', title: "#{label} · kateri dan izbrati za redno srečanje?", lead: note.fetch(:calendar),
      sessions:, selected: note.fetch(:meeting), tip: 'Izločeni so zakonsko dela prosti dnevi. Počitnice in morebitno zaprtje prostora upoštevajte posebej. Datoteka CSV vsebuje datume izbranega dneva v tednu po izločitvi dela prostih dni.',
      prompt: 'Dan v tednu', options:, link: '/tedenski-koledar/', action: 'Razporedite uro v tedenski načrt' }
  end

  def self.capacity(first, last, label)
    result = CalendarEngine.working_days(first, last)
    dates = result.fetch(:dates)
    groups = dates.group_by { |d| [d.cwyear, d.cweek] }
    full_weeks = groups.select { |_week, days| days.length == 5 }.values
    lead = if first.month == 1 && last.month == 12
      period(first.year, nil).fetch(:work)
    else
      block = full_weeks.first
      "Prvi polni teden za delo od ponedeljka do petka traja od #{named(block.first)} do #{named(block.last)}. Za načrt brez nadur izberite dolžino dneva in odštejte čas, ki ga boste porabili za druge naloge."
    end
    { kind: 'capacity', title: "#{label} · koliko časa ostane za projekt?", lead:,
      capacity: dates.size, rows: [['Po koledarju', "#{dates.size} × 8 h"], ['Po dveh dneh odsotnosti', duration((dates.size-2)*480)]],
      tip: 'Od ponedeljka do petka so prazniki že izločeni. Vnesite le odsotnost na preostalih delovnih dnevih. Izračun je namenjen razporejanju časa, ne obračunu plače.',
      link: "/kalkulator-delovnih-dni/?mode=range&from=#{first.iso8601}&to=#{last.iso8601}&hours=8&holidays=1&start=1&end=1", action: 'Odprite isto obdobje z drugim urnikom' }
  end

  def self.breaks(year, season: false)
    windows = CalendarEngine.break_windows(year, season ? 2 : 5)
    planner_links = []
    options = (season ? [[1,3],[4,6],[7,9],[10,12]] : (0..5).to_a).map do |value|
      pick = windows.find do |item|
        if season
          item[:from].month >= value[0] && item[:to].month <= value[1]
        else
          item[:leave] <= value
        end
      end
      start, finish, leave, length = pick.values_at(:from, :to, :leave_dates, :total)
      planner_links << "/nacrtovalnik-dopusta/?year=#{year}&mode=single&budget=#{season ? 2 : value}&from=#{start.iso8601}&to=#{finish.iso8601}#vacation-controls"
      title = season ? "#{MONTHS[value[0]-1].capitalize} do #{MONTH_GEN[value[1]-1]}" : value.to_s
      [title, [['Skupaj dni oddiha', length.to_s], ['Od prvega do zadnjega dne', "#{named(start)} (#{weekday(start)}) do #{named(finish)} (#{weekday(finish)})"],
               ['Dopust potrebujete', leave.empty? ? 'Noben dan' : leave.map { |d| named(d) }.join(', ')]]]
    end
    { kind: 'breaks', title: season ? "Kako z enim ali dvema dnevoma dopusta podaljšati vikend v letu #{year}?" : "Koliko oddiha dobite za nekaj dni dopusta v letu #{year}?",
      prompt: season ? 'Četrtletje' : 'Največ dni dopusta', options:,
      lead: season ? 'Primerjajte najdaljše oddihe v posameznih delih leta. Pri delu od ponedeljka do petka za sobote, nedelje in dela proste praznike ne potrebujete dopusta.' :
        'V ponedeljek, 26. aprila 2027, lahko z enim dnem dopusta povežete vikend s torkovim praznikom. Koliko zaporednih dni lahko dobite še v drugih mesecih? Izberite, koliko dni dopusta bi porabili pri delu od ponedeljka do petka.',
      tip: "Oddih vključuje vikend in je v celoti znotraj #{season ? 'izbranega četrtletja' : "leta #{year}"}. Ob enaki dolžini ima prednost manjša poraba dopusta, nato zgodnejši začetek.",
      planner_links:, link: planner_links.first, action: 'Odprite termin v načrtovalniku' }
  end

  def self.sun(city)
    records = (1..12).map do |m|
      date = Date.new(YEAR,m,15)
      result = SunEngine.calculate(date, city)
      sunset = result.fetch(:set)
      [date, sunset.hour * 60 + sunset.min, result.fetch(:civil_dusk)]
    end
    high = records.max_by { |_d,s,_c| s }
    low = records.min_by { |_d,s,_c| s }
    name = SunEngine::CITIES.fetch(city).first
    # These are twelve samples, not the first and last suitable dates of a year.
    after_work = records.filter_map { |date, sunset, _dusk| date if sunset >= 17 * 60 + 90 }
    lead = "Če se na enourni sprehod odpravite ob 17.00, potrebujete za pol ure rezerve zahod ob 18.30 ali pozneje. Med 12 preverjenimi datumi v letu #{YEAR} je prvi tak dan #{named(after_work.first)}, zadnji pa #{named(after_work.last)}."
    lead << " Pozimi je treba začeti prej. Za #{named(low[0])} je najpoznejši odhod ob #{clock(low[1]-90)}, za #{named(high[0])} pa ob #{clock(high[1]-90)}."
    options = records.map do |date, sunset, dusk|
      ["#{named(date)} #{YEAR}", [['Začetek enournega sprehoda', clock(sunset-90)],
        ['Vrnitev pol ure pred zahodom', clock(sunset-30)], ['Zahod', clock(sunset)], ['Konec civilnega mraka', dusk.strftime('%H.%M')]]]
    end
    { kind: 'sun', title: "#{name} · kdaj po službi še ujamete svetlobo?",
      lead:,
      prompt: 'Sredina meseca', options:,
      tip: 'Od izračunanega zahoda smo odšteli 60 minut hoje in 30 minut rezerve. Ure veljajo za središče kraja in ravno obzorje. V senci pobočja ali stavb lahko neposredna svetloba izgine prej.',
      link: '/blog/nacrt-izleta-po-svetlobi/', action: 'Kako prilagoditi pot dejanskemu obzorju' }
  end

  def self.moon(first, last, label, index)
    year = first.year
    note = period(year, index)
    if year == 2026
      events = LunarPhaseSchedule.events.select { |r| r['date'].between?(first.iso8601, last.iso8601) }
      min, max = events.each_cons(2).minmax_by { |a,b| Time.iso8601(b['utc']) - Time.iso8601(a['utc']) }
      rows = [min,max].zip(['Najkrajši razmik','Najdaljši razmik']).map do |(a,b), key|
        time = (Time.iso8601(b['utc']) - Time.iso8601(a['utc'])).div(60)
        [key, "#{a['label']} (#{short(Date.iso8601(a['date']))}) in #{b['label'].downcase} (#{short(Date.iso8601(b['date']))}) · #{time.div(1440)} dni in #{duration(time%1440)}"]
      end
      return { kind: 'phases', title: "#{label} · koliko časa je med menama?",
               lead: note.fetch(:moon), tip: 'Prikazani razmiki veljajo za zaporedni meni znotraj obdobja. Računamo v času UTC, da premik ure ne spremeni trajanja.',
               rows:, link: '/lunine-mene/', action: 'Preverite vse trenutke po slovenskem času' }
    end
    days = LunarCalendar.period(year,index)
    extremes = days.minmax_by { |row| row.fetch('geocentricDistanceKm') }
    options = days.group_by { |row| row.fetch('weekdayMonday') }.sort.map do |number, dates|
      low, high = dates.minmax_by { |row| row.fetch('illuminationFraction') }
      [DAYS[number-1].capitalize, [low,high].zip(['Najmanjši osvetljeni delež','Največji osvetljeni delež']).map do |row, key|
        [key, "#{named(Date.iso8601(row.fetch('date')))} · #{LunarCalendar.percent(row)} · #{row.fetch('phaseNameSl')}"]
      end]
    end
    near, far = extremes.map { |row| "#{named(Date.iso8601(row['date']))} (#{row['geocentricDistanceKm'].round} km)" }
    { kind: 'moon', title: "#{label} · dve primerjavi za opazovalni dnevnik", prompt: 'Prosti dan za opazovanje', options:,
      lead: note.fetch(:moon), selected: note.fetch(:sky),
      tip: "Med izračuni za lokalno poldne je razdalja med središčema Zemlje in Lune najmanjša #{near}, največja pa #{far}. Za vidnost zvečer preverite še obzorje in oblačnost.",
      link: '/lunin-vzhod-in-zahod/', action: 'Kdaj bo Luna nad obzorjem?' }
  end

  def self.holidays(first, last)
    dates = CalendarEngine.work_free_dates(first, last)
    work, weekend = dates.partition { |d| d.cwday <= 5 }
    blocks = dates.group_by { |d| (d.month-1)/3 }
    options = (0..3).map do |q|
      days = blocks.fetch(q, [])
      ["#{MONTHS[3*q].capitalize} do #{MONTH_GEN[3*q+2]}", [
        ['Med tednom', date_list(days & work)], ['V soboto ali nedeljo', date_list(days & weekend)],
        ['Manj ur pri osemurnem delovniku', "#{(days & work).size * 8} h"]
      ]]
    end
    { kind: 'holidays', title: "Kateri prazniki leta #{first.year} skrajšajo delovni teden?",
      lead: "V letu #{first.year} je #{dates.size} različnih zakonsko dela prostih datumov. Ob delovniku od ponedeljka do petka jih upoštevate #{work.size}. Ob koncu tedna jih je #{weekend.size}, zato teh datumov pri štetju delovnih dni ne odštevajte še enkrat.",
      prompt: 'Četrtletje', options:, link: "/delovni-dnevi/#{first.year}/", action: 'Primerjajte ure po mesecih' }
  end

  def self.moving_days(year)
    day = CalendarEngine.easter(year)
    examples = { 'Pustni torek' => -47, 'Pepelnica' => -46, 'Cvetna nedelja' => -7, 'Velikonočni ponedeljek' => 1, 'Binkošti' => 49 }
    rows = examples.map { |name, offset| [name, "#{full(day+offset)} (#{format('%+d',offset)})"] }
    { kind: 'movable', title: "Pet datumov, ki jih določa velika noč #{year}",
      lead: "Velikonočna nedelja je #{named(day)}. Če ta dan vzamete za izhodišče, negativna števila pomenijo število dni pred njim, pozitivna pa po njem. Pust in binkošti se tako vsako leto premakneta skupaj z veliko nočjo.",
      rows:, link: '/datumski-kalkulator/', action: 'Preizkusite premik z lastnim datumom' }
  end

  FOCUS = [
    %w[sveti-trije-kralji prazniki], %w[svecnica pomembni-dnevi], %w[gregorjevo prazniki],
    %w[svetovni-dan-zemlje prazniki], %w[svetovni-dan-cebel prazniki], %w[kresna-noc pomembni-dnevi],
    %w[praznik-murske-sobote pomembni-dnevi], %w[mednarodni-dan-mladih pomembni-dnevi],
    %w[evropski-dan-jezikov pomembni-dnevi], %w[svetovni-dan-uciteljev pomembni-dnevi],
    %w[martinovo prazniki], %w[miklavz prazniki]
  ].freeze

  def self.occasions(month)
    slug, family = FOCUS.fetch(month-1)
    events = CalendarEvent.where(slug: slug, on: Date.new(YEAR,1,1)..Date.new(CalendarEngine::YEARS.last,12,31)).order(:on)
    rows = events.map do |event|
      preparation = event.on - 7
      ["#{event.on.year} · #{weekday(event.on)}", "#{named(event.on)} (teden prej #{named(preparation)})"]
    end
    title = days.fetch(slug).first
    lead = [
      'Če v skupini gostite kolednike po novem letu, začnite usklajevanje v zadnjih dneh decembra. Pri pregledu januarskih dogodkov hitro spregledate priprave v starem letu.',
      'Za izdelavo sveč primerjajte teden pred svečnico z razpoložljivostjo prostora. Če želeni termin pade na delavnik, izberite bližnjo soboto in jo vpišite posebej.',
      'Pripravo gregorčka lahko začnete teden pred gregorjevim. Na krajevnem programu nato poiščite še uro spuščanja lučk, ki je pogosto na predvečer.',
      'Če bo okoljska delavnica na dan Zemlje, si teden prej zabeležite pregled izbrane poti in dostopnosti ter rezervni načrt za dež.',
      'Za obisk čebelarja je teden pred dnevom čebel koristen trenutek za potrditev skupine in ure. Termin obiska dogovorite z gostiteljem glede na njegove obveznosti.',
      'Pri iskanju večernega programa okoli kresne noči preverite leto objave. Tradicionalni datum in sobota, na katero je vezana krajevna prireditev, se pogosto razlikujeta.',
      'Ob julijskem občinskem prazniku v Murski Soboti primerjajte dan slovesnosti s poletnim urnikom prevozov. Za prihod med tednom preverite tudi vožnje zunaj šolskega leta.',
      'Ob avgustovskem dnevu mladih dogovorite rok za prijave pred izvedbo. Oglejte si, kateri dan tedna boste morali potrditi število udeležencev.',
      'Za jezikovno delavnico pripravite pare učencev iz različnih skupin. En teden pred evropskim dnevom jezikov preverite, ali imajo v urniku skupno uro.',
      'Po začetku pouka je za pripravo razrednega voščila pogosto dovolj ena ura. Če 5. oktober pade na konec tedna, uporabite urnik in poiščite bližnji šolski dan.',
      'Za martinovanje primerjajte dva vikenda ob 11. novembru. Izpis kaže koledarski dan sv. Martina, pravo izvedbo in povratni prevoz preverite pri prireditelju.',
      'Prve priprave na Miklavža lahko padejo že v november. Rok za prijavo na otroško predstavo ali sprevod poiščite posebej, saj ga določi krajevni organizator.'
    ].fetch(month - 1)
    { kind: 'focus', title: "#{MONTHS[month-1].capitalize} · #{events.first.title}", lead:,
      rows:, tip: 'V oklepaju je predlog, kdaj začeti priprave. Uro in kraj določite po dejanskem programu.',
      link: "/#{family}/#{slug}/", action: title }
  end

  def self.iso_weeks(year)
    start = Date.commercial(year, 1, 1)
    last = Date.new(year,12,28).cweek
    finish = Date.commercial(year, last, 7)
    rows = [1, 2, last-1, last].map do |n|
      monday = Date.commercial(year,n,1)
      ["#{n}. teden · #{n.odd? ? 'skupina A' : 'skupina B'}", "#{short(monday)}#{monday.year} do #{short(monday+6)}#{(monday+6).year}"]
    end
    warning = if last == 53
      'Če izmenjujete dve ekipi brez prekinitve, po 53. tednu obrnite oznaki. Tako ista ekipa ne bo na vrsti dva tedna zapored.'
    else
      'Če boste s parnostjo tedna delili obveznosti med dve ekipi, začne naslednje leto po 52. tednu znova skupina A.'
    end
    { kind: 'weeks', title: "Izmenjava skupin po tednih ISO #{year}",
      lead: "Prvi ponedeljek tedenskega leta je #{named(start)} #{start.year}. Zadnja nedelja je #{named(finish)} #{finish.year}. #{warning}",
      rows:, link: '/razpored-izmen/', action: 'Nastavite neprekinjen ritem izmen' }
  end
end
