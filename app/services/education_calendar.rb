class EducationCalendar
  PAGES = {
    '/solski-koledar/' => {
      kind: 'school', title: 'Šolski koledar 2026/2027: pouk, počitnice in izpiti',
      heading: 'Šolski koledar 2026/2027', eyebrow: 'OSNOVNE IN SREDNJE ŠOLE',
      description: 'Šolski koledar 2026/2027 za osnovne in srednje šole v Sloveniji. Pouk, počitnice, NPZ in izpitni roki z izbiro razreda, tiskom in izvozom ICS.',
      intro: 'Kdaj se konča pouk v šolskem letu 2026/2027? Devetošolci prejmejo spričevala 15. junija, učenci od 1. do 8. razreda pa 24. junija. Za srednje šole izberite še letnik.'
    },
    '/matura/2027/' => {
      kind: 'matura', title: 'Matura 2027: datumi izpitov, prijav in rezultatov',
      heading: 'Matura 2027', eyebrow: 'OD PRIJAVE DO REZULTATOV',
      description: 'Koledar mature 2027 z uradnimi datumi RIC za splošno in poklicno maturo. Preverite prijave, izpite in rezultate po rokih ter prenesite izbrane datume.',
      intro: 'Za spomladanski rok mature 2027 se je treba prijaviti do 30. marca. Kaj sledi, je odvisno od vrste mature. Primerjajte predmete, pisne izpite in julijska datuma objave rezultatov.'
    },
    '/matura/2027/splosna/' => {
      kind: 'matura', exam_type: 'general', title: 'Splošna matura 2027: koledar izpitov po predmetih',
      heading: 'Splošna matura 2027', eyebrow: 'URADNI ROKI RIC',
      description: 'Datumi splošne mature 2027: esej, pisni izpiti po predmetih, ustni roki, prijave in rezultati. Sestavite svoj pregled ter ga natisnite ali izvozite v ICS.',
      intro: 'Slovenščina na spomladanskem roku splošne mature 2027 ima dva pisna termina. Esej pišete 4. maja, drugo polo 31. maja. Med njima so že prvi pisni izpiti iz drugih predmetov.'
    },
    '/matura/2027/poklicna/' => {
      kind: 'matura', exam_type: 'vocational', title: 'Poklicna matura 2027: datumi izpitov in rezultatov',
      heading: 'Poklicna matura 2027', eyebrow: 'URADNI ROKI RIC',
      description: 'Koledar poklicne mature 2027: pisni izpiti, drugi in četrti predmet, ustno obdobje, prijave ter rezultati. Izbor predmetov, tisk in prenos ICS.',
      intro: 'Pri poklicni maturi 2027 je pisni izpit iz drugega predmeta 7. junija. Za četrti predmet je v spomladanskem roku objavljeno obdobje, točen dan pa določi šola.'
    },
    '/npz/' => {
      kind: 'npz', title: 'NPZ 2027: datumi, predmeti in rezultati po razredih',
      heading: 'NPZ 2027', eyebrow: 'NACIONALNO PREVERJANJE ZNANJA',
      description: 'Koledar NPZ 2027 za 3., 6. in 9. razred. Preverite datume pisanja, rezultate, roke za vpogled in tretji predmet. Izbrane datume shranite kot PDF ali ICS.',
      intro: 'Kateri razred piše NPZ 24. marca 2027? Šesti ima tuji jezik, deveti tretji predmet, tretji pa ta dan nima preizkusa. Tu so še skupni termini in roki za vpogled po razredih.'
    },
    '/npz/3-razred/' => {
      kind: 'npz', grade: '3', title: 'NPZ 2027 za 3. razred: datumi in rezultati',
      heading: 'NPZ 2027 · 3. razred', eyebrow: 'JEZIK IN MATEMATIKA',
      description: 'NPZ v 3. razredu 2027: jezik 22. marca, matematika 1. aprila in dosežki 6. maja. Uradni roki, vpogledi, tisk in prenos datumov v koledar.',
      intro: 'Tretješolci pišejo NPZ iz učnega jezika 22. marca in iz matematike 1. aprila 2027. Za starše je pomemben tudi maj, ko si lahko z otrokom ogledajo ovrednotena preizkusa.'
    },
    '/npz/6-razred/' => {
      kind: 'npz', grade: '6', title: 'NPZ 2027 za 6. razred: predmeti, datumi in dosežki',
      heading: 'NPZ 2027 · 6. razred', eyebrow: 'JEZIK, TUJI JEZIK IN MATEMATIKA',
      description: 'NPZ za 6. razred 2027: jezik 22. marca, tuji jezik 24. marca, matematika 1. aprila in dosežki 3. maja. Tisk in izvoz uradnih datumov ICS.',
      intro: 'Učenci 6. razreda pišejo NPZ 22. in 24. marca ter 1. aprila 2027. Prvima preizkusoma sledi daljši presledek do matematike. Rezultate pričakujte v ponedeljek, 3. maja.'
    },
    '/npz/9-razred/' => {
      kind: 'npz', grade: '9', title: 'NPZ 2027 za 9. razred: tretji predmet in datumi',
      heading: 'NPZ 2027 · 9. razred', eyebrow: 'PREGLED ZA DEVETOŠOLCE',
      description: 'Datumi NPZ za 9. razred 2027: jezik, matematika, tretji predmet, dosežki in vpogledi. Preverite koledar in ga shranite kot PDF ali ICS.',
      intro: 'Deveti razred ima tretji predmet v sredo, 24. marca 2027. Katerega bo učenec pisal, je odvisno od šole. Prve dosežke vseh treh preizkusov bo izvedel 20. aprila.'
    },
    '/studijski-koledar/' => {
      kind: 'study', title: 'Študijski koledar 2026/2027: semestri in izpitna obdobja',
      heading: 'Študijski koledar 2026/2027', eyebrow: 'OD OKTOBRA DO SEPTEMBRA',
      description: 'Študijski koledar 2026/2027 za slovenske univerze in izbrane članice. Primerjajte semestre ter izpitna obdobja in prenesite svoj koledar ICS.',
      intro: 'Zimsko izpitno obdobje 2027 se v Ljubljani začne 18. januarja, v Mariboru teden pozneje. Izberite univerzo in preverite, kateri del semestra je namenjen predavanjem in kateri izpitom.'
    }
  }.freeze
  TIMETABLE = {
    title: 'Šolski urnik: ustvarite in natisnite tedenski razpored',
    heading: 'Moj šolski urnik',
    description: 'Sestavi šolski urnik s predmeti, učilnicami in domačimi nalogami. Natisni tedenski planer kot PDF ali izvozi ure za šolsko obdobje v ICS.'
  }.freeze
  LINKS = [
    ['Šolski koledar', '/solski-koledar/'], ['Šolske počitnice', '/solske-pocitnice/'],
    ['Matura 2027', '/matura/2027/'], ['NPZ 2027', '/npz/'],
    ['Študijski koledar', '/studijski-koledar/'], ['Šolski urnik', '/solski-urnik/']
  ].freeze

  def self.paths = PAGES.keys
  def self.page(path) = PAGES[path]
  def self.data = JSON.parse(Rails.root.join('public/education/data.json').read)

  attr_reader :config, :data, :path

  def initialize(path:)
    @path = path
    @config = PAGES.fetch(path)
    @data = self.class.data
  end

  def kind = config.fetch(:kind)
  def initial
    { 'level' => 'primary', 'region' => 'west', 'grade' => config[:grade] || 'all',
      'stage' => 'all', 'examType' => config[:exam_type] || 'general', 'session' => 'spring',
      'institution' => 'ul', 'category' => 'all', 'subjects' => [], 'upcoming' => false }
  end

  def events
    data.fetch('events').select do |e|
      matches = e['kind'] == kind || (kind == 'school' && e['kind'] == 'npz')
      matches && (!config[:exam_type] || e['examType'] == config[:exam_type]) &&
        (!config[:grade] || e.fetch('grades', []).include?(config[:grade].to_i))
    end
  end

  def filtered(state = initial, today: Time.current.in_time_zone('Europe/Ljubljana').to_date.iso8601)
    events.select do |e|
      next false if kind == 'school' && ((e['level'] || 'primary') != state['level'] || (e['region'] && e['region'] != state['region']))
      next false if state['grade'] != 'all' && e['grades'] && !e['grades'].include?(state['grade'].to_i)
      next false if kind == 'school' && state['level'] == 'secondary' && state['stage'] != 'all' && e['stage'] && e['stage'] != state['stage']
      next false if kind == 'matura' && (e['examType'] != state['examType'] || (state['session'] != 'all' && e['session'] != 'both' && e['session'] != state['session']))
      next false if kind == 'study' && state['institution'] != 'all' && e['institution'] != state['institution']
      next false if state['category'] != 'all' && e['category'] != state['category']
      next false if state['subjects'].any? && e['subjects'] && (state['subjects'] & e['subjects']).empty?
      next false if state['upcoming'] && e['end'] < today
      true
    end
  end

  def range = data.fetch(kind == 'study' ? 'studyRange' : kind == 'matura' ? 'maturaRange' : 'schoolRange')
  def sources = data.fetch('sources').select { |s| events.any? { |e| e['source'] == s['id'] } }
  def source(id) = data.fetch('sources').find { |s| s['id'] == id }
  def date_label(date) = Date.iso8601(date).strftime('%-d. %-m. %Y')
  def range_label(event) = event['start'] == event['end'] ? date_label(event['start']) : "#{date_label(event['start'])}–#{date_label(event['end'])}"
  def next_event(today: Time.current.in_time_zone('Europe/Ljubljana').to_date.iso8601)
    filtered.find { |e| e['start'] >= today }
  end
  def context(event)
    parts = []
    parts << (event['examType'] == 'general' ? 'Splošna matura' : 'Poklicna matura') if event['examType']
    parts << "#{event['grades'].join(', ')}. razred" if event['kind'] == 'npz'
    parts << data.fetch('institutions').find { |i| i['id'] == event['institution'] }&.fetch('name') if event['institution']
    parts.compact.join(' · ')
  end
  def payload
    { kind: kind, path: path, config: config, initial: initial, range: range,
      reviewedAt: data.fetch('reviewedAt'), categories: data.fetch('categories'), subjects: data.fetch('subjects'),
      institutions: data.fetch('institutions'), sources: sources, events: events }
  end

  def questions
    common = ['Ali se uvoženi koledar samodejno posodablja?', 'Datoteka ICS je enkraten posnetek izbranih datumov. Če RIC, ministrstvo ali ustanova spremeni razpored, ponovno preverite vir in prenesite posodobljen koledar.']
    own = case kind
    when 'school'
      [
        ['Zakaj šolsko leto sega čez dve koledarski leti?', 'Pregled šolskega leta 2026/2027 poteka od septembra 2026 do avgusta 2027. Srednješolski jesenski izpitni rok se nadaljuje do 27. septembra 2027 in je v seznamu prikazan v celoti.'],
        ['Ali imajo vsi učenci in dijaki enake datume?', 'Ne. Zimske počitnice so odvisne od lokacije šole. Pouk se v 9. razredu konča 15. junija 2027, v zaključnih letnikih srednje šole 21. maja, za druge učence in dijake pa 24. junija. Šola določi posamezne izpitne termine.']
      ]
    when 'matura'
      [
        ['Ali je obdobje ustnih izpitov moj osebni termin?', 'Ne. RIC objavi skupno obdobje, osebni dan in uro pa določi šola. V spomladanskem roku je redno obdobje od 9. do 23. junija 2027; izjemoma lahko šola izvede ustni izpit tudi 29. maja ali 5. junija.'],
        ['Kako dodam peti predmet ob poklicni maturi?', 'Peti predmet je izpit splošne mature. V pregledu splošne mature izberite ta predmet in izvozite njegove datume posebej; nato ga dodajte koledarju poklicne mature. Preverite tudi pogoje in prijavo na šoli.'],
        ['Zakaj imajo jesenski izbirni predmeti več možnih datumov?', 'Koledar RIC navaja več izpitnih dni za tuje jezike in izbirne predmete. Razpored posameznih predmetov preverite na šoli. Ti dnevi so zato označeni kot šolski razpored.']
      ]
    when 'npz'
      [
        ['Ali 3., 6. in 9. razred prejmejo dosežke isti dan?', 'Ne. Prva seznanitev z dosežki je za 9. razred 20. aprila 2027, za 6. razred 3. maja in za 3. razred 6. maja. Razlikujejo se tudi obdobja vpogledov in poizvedb.'],
        ['Kateri je tretji predmet v 9. razredu?', 'Predmet je določen za posamezno šolo. V koledarju je naveden skupni datum 24. marec 2027; ime predmeta preverite pri svoji šoli oziroma v uradni objavi.']
      ]
    else
      [
        ['Ali je izpitno obdobje čas počitnic?', 'Izpitna obdobja so namenjena izpitom in drugim študijskim obveznostim. Proste dneve prikazujemo le, kadar jih izbrana ustanova izrecno objavi.'],
        ['Ali univerzitetni koledar velja za vsako fakulteto?', 'Univerzitetni okvir se lahko po članicah in programih prilagodi. Pri Univerzi v Novem mestu sta prikazana ločena koledarja FIŠ in FEI. Za osebne obveznosti preverite še razpored svojega programa.']
      ]
    end
    own + [common]
  end
end
