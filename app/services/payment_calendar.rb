class PaymentCalendar
  OVERVIEW_YEAR = 2027
  REVIEWED_ON = '2026-12-12'.freeze
  SOCIAL_YEAR = 'mddsz2027'.freeze
  SOCIAL_REVIEW = '2026-12-19'.freeze
  ZPIZ_RULE = 'https://pisrs.si/pregledPredpisa?sop=2012-01-3693'.freeze
  PENSION_APPLICATION = 'https://ezpiz.zpiz.si/cms/content2019/starostna-pokojnina'.freeze
  WINTER_SUPPLEMENT = 'https://www.zpiz.si/cms/content2019/zimski-dodat'.freeze
  SOCIAL_PLANS = 'https://www.gov.si/podrocja/socialna-varnost/pravice-iz-javnih-sredstev-socialnovarstveni-programi-in-ukrepi-na-podrocju-socialnega-varstva/'.freeze
  CARE_ALLOWANCE = 'https://e-uprava.gov.si/si/podrocja/vloge/vloga.html?id=5025&lang=si'.freeze
  STUDY_ALLOWANCE = 'https://e-uprava.gov.si/si/podrocja/vloge/vloga.html?id=8329&lang=si'.freeze
  ZOIS_FORMS = 'https://www.srips-rs.si/sl/stipendije/zois'.freeze
  PAGES={
    '/izplacila-pokojnin/'=>{kind:'pension',title:'Izplačila pokojnin 2027 in vloga za pokojnino pri ZPIZ',heading:'Izplačila pokojnin 2027',description:'Preverite mesečni pregled nakazil pokojnin za leto 2027, naslednje potrjeno izplačilo, letni in zimski dodatek ter postopek za prvo starostno pokojnino pri ZPIZ.'},
    '/izplacila-socialnih-transferjev/'=>{kind:'social',title:'Koledar izplačil socialnih transferjev CSD za leto 2027',heading:'Izplačila socialnih transferjev 2027',description:'Mesečni pregled objavljenih datumov CSD za 2027 in arhiv 2026. Otroški in varstveni dodatek, socialna pomoč, štipendije in vloge.'}
  }.freeze
  def self.data = @data ||= JSON.parse(Rails.root.join('public/payments/data.json').read)
  def self.paths = PAGES.keys
  def self.page(path) = PAGES[path]
  attr_reader :kind
  def initialize(path:,today:Time.zone.today)
    @kind=PAGES.fetch(path).fetch(:kind);@today=today
  end
  def pension? = kind=='pension'
  def source_id = pension? ? 'zpiz' : SOCIAL_YEAR
  def reviewed_on = pension? ? REVIEWED_ON : SOCIAL_REVIEW
  def source_ids = pension? ? ['zpiz'] : ['csd', SOCIAL_YEAR]
  def plan = events.select { |e| e['source_id'] == SOCIAL_YEAR }.sort_by { |e| e['source_row'] }
  def initial_month
    return 'all' if pension?
    @today.year == OVERVIEW_YEAR ? @today.strftime('%Y-%m') : '2027-01'
  end
  def source = self.class.data.fetch('sources').fetch(source_id)
  def events = self.class.data.fetch('events').select{|event|source_ids.include?(event.fetch('source_id'))}
  def categories = self.class.data.fetch('categories').select{|_,category|source_ids.include?(category.fetch('source_id'))}
  def next_event
    first_date = (pension? ? @today : @today.next_day).iso8601
    events.find { |event| event.fetch('date') >= first_date }
  end
  def label(event) = event.fetch('label') { categories.fetch(event.fetch('category')).fetch('label') }
  def calendar_path(category=nil) = "/payments/#{category || (pension? ? 'pokojnine':'socialni-transferji')}-#{pension? ? 2026 : OVERVIEW_YEAR}.ics"
  def payload
    years = pension? ? 2026 : OVERVIEW_YEAR
    self.class.data.slice('version').merge('events'=>events,'categories'=>categories,
      'kind'=>kind,'overview_year'=>OVERVIEW_YEAR,'plan_year'=>years,
      'checked_on'=>source['checked_on'],'sources'=>self.class.data['sources'].slice(*source_ids))
  end

  def year_overview
    year = OVERVIEW_YEAR
    by_month = events.select { |event| event.fetch('date').start_with?("#{year}-") }.group_by { |event| event.fetch('date')[0, 7] }
    holidays = pension? ? CalendarEngine.statutory_work_free_events(year).map { |event| event.fetch(:on) }.to_set : []
    (1..12).map do |month|
      start = Date.new(year, month, 1)
      confirmed = by_month.fetch(start.strftime('%Y-%m'), [])
      latest = start.end_of_month
      latest -= 1 while pension? && (latest.saturday? || latest.sunday? || holidays.include?(latest))
      { month: start, confirmed: confirmed, latest: pension? && confirmed.empty? ? latest : nil }
    end
  end

  def current_sources
    pension? ? [
      ['ZPIZ – Izplačilni dnevi', source.fetch('url')],
      ['PISRS – ZPIZ-2, členi 98, 98.a in 111', ZPIZ_RULE],
      ['ZPIZ – Zimski dodatek in naknadno izplačilo', WINTER_SUPPLEMENT],
      ['ZPIZ – Starostna pokojnina in oddaja zahteve', PENSION_APPLICATION]
    ] : [
      ['GOV.SI – Terminski plan 2027 (Excel)', source.fetch('url')],
      ['Ministrstvo – terminski plani izplačil', SOCIAL_PLANS],
      ['CSD – arhiv izplačil za 2026', self.class.data.dig('sources', 'csd', 'url')],
      ['eUprava – Vloga za varstveni dodatek', CARE_ALLOWANCE],
      ['eUprava – Državna štipendija za polnoletne dijake in študente', STUDY_ALLOWANCE],
      ['Javni štipendijski sklad – Zoisove štipendije', ZOIS_FORMS]
    ]
  end

  # The numeric ID is the form behind eUprava's “Oddajte vlogo” action.
  # Keep the public instructions alongside it for people without a digital ID.
  def social_applications
    return [] if pension?

    {
      'Otroci in štipendije' => [
        ['Otroški dodatek, vrtec in državna štipendija', 'Če hkrati urejate denarno socialno pomoč, varstveni dodatek, subvencijo najemnine ali zdravstvene prispevke, uporabite polno vlogo za pravice iz javnih sredstev.', 8328],
        ['Državna štipendija za polnoletne', 'Za dijake in študente brez partnerja in otrok, ki sami zaprosijo za nakazilo na svoj račun.', 8329],
        ['Zoisova štipendija 2026/2027', 'Samo za nadaljnje prejemanje že priznane štipendije. Pred oddajo preverite rok.', 9225],
        ['Dodatek za veliko družino', 'Če ste vložili vlogo za otroški dodatek, CSD o tem dodatku odloči po uradni dolžnosti.', 683]
      ],
      'Denarna pomoč in oskrba' => [
        ['Denarna socialna pomoč', 'Polna vloga za pravice iz javnih sredstev. Uporabite jo tudi za več pravic hkrati.', 1468, { pdf: 22470, word: 22435 }],
        ['Izredna denarna socialna pomoč', 'Za izredne stroške. Vpišite namen in znesek, ki ga potrebujete.', 4045, { pdf: 22475, word: 22433 }],
        ['Varstveni dodatek', 'Z isto vlogo lahko zaprosite tudi za denarno socialno pomoč.', 5025, { word: 21430 }],
        ['Oskrbovalec družinskega člana', 'Za uveljavljanje pravice in izbiro oskrbovalca.', nil, { pdf: 'https://www.gov.si/assets/ministrstva/MDDSZ/MSP/Dolgotrajna-oskrba/Vloge/Vloga-za-uveljavljanje-pravice-do-oskrbovalca-druzinskega-clana-in-izbiro-oskrbovalca-druzinskega-clana.pdf' }]
      ],
      'Rojstvo in starševstvo' => [
        ['Pomoč ob rojstvu otroka', 'Vloga za državno pomoč ob rojstvu otroka.', 3525],
        ['Pravice ob rojstvu otroka – mati', nil, 5645],
        ['Pravice ob rojstvu otroka – oče ali druga oseba', nil, 5665],
        ['Starševski dodatek', nil, 6325]
      ],
      'Nega otroka in druge pravice' => [
        ['Dodatek za nego otroka', nil, 7146],
        ['Delno plačilo za izgubljeni dohodek', nil, 1448],
        ['Krajši delovni čas zaradi starševstva', 'Vloga za plačilo prispevkov za socialno varnost.', 6326],
        ['Pomoč pri nakupu vinjete', nil, 7145]
      ]
    }
  end

  def application_instructions(id)
    return unless id

    prefix = [8328, 8329, 9225, 1468, 5025, 6325, 7146, 7145].include?(id) ? '/si' : ''
    "https://e-uprava.gov.si#{prefix}/podrocja/vloge/vloga.html?id=#{id}&lang=si"
  end

  def application_actions(id, files)
    return [[:online, 'Začni vlogo', "https://e-uprava.gov.si/storitve/pripraviObrazec.esju?id=#{id}"]] unless files

    files.map do |kind, target|
      url = target.is_a?(Integer) ? "https://e-uprava.gov.si/.download/vloge/datoteka?file=#{target}" : target
      [kind, kind == :pdf ? 'Prenesi PDF' : 'Prenesi Word', url]
    end
  end

  def application_categories(form_id)
    case form_id
    when 8328 then %w[otroski-dodatek stipendije]
    when 8329, 9225 then %w[stipendije]
    when 683, 7146 then %w[druzinski-dodatki]
    when 1468 then %w[socialna-pomoc-1 socialna-pomoc-2]
    when 5025 then %w[varstveni-dodatek]
    when 3525, 6325 then %w[starsevski-dodatek]
    when 5645, 5665, 1448, 6326 then %w[starsevska-nadomestila]
    when 7145 then %w[vinjete]
    when nil then %w[oskrbovalec]
    else []
    end
  end

  def application_steps
    return [] unless pension?

    [
      ['Preverite pogoje in zavarovalno dobo', 'Za starostno pokojnino v 2027 praviloma potrebujete 65 let in najmanj 15 let zavarovalne dobe ali 60 let in 40 let pokojninske dobe brez dokupa. Pri ZPIZ preverite dobo v tujini, morebitna znižanja starosti in osebne posebnosti.', [['Izračun pogojev upokojitve', '/kalkulator-upokojitve/']]],
      ['Vložite zahtevo pri ZPIZ', 'ZPIZ priporoča oddajo približno dva meseca pred zaključkom dela. Zahtevo lahko vložite z eVloge ZA VSE, prek Moj eZPIZ, po pošti ali osebno. Preglejte tudi zahtevana dokazila za svoj primer.', [['Uradna zahteva in dokazila', PENSION_APPLICATION]]],
      ['Preverite odločbo in prvo nakazilo', 'Začetek pravice in način izplačevanja preverite v odločbi. Če čakate na prvo nakazilo, pri ZPIZ preverite stanje zadeve in podatke za izplačilo. Termini na tej strani veljajo za redne mesečne pokojnine.', [['ZPIZ – informacije o nakazilih', source.fetch('url')]]]
    ]
  end

  def faq
    if pension?
      [
        ['Kdaj bo naslednje izplačilo pokojnine?', 'Naslednji objavljeni datum je izpostavljen na vrhu strani. Upoštevamo lokalni datum v Sloveniji in izključno objavljeni koledar ZPIZ. Ko zmanjka potrjenih prihodnjih datumov, vas usmerimo na uradni vir.'],
        ['Ali je izplačilo vedno zadnji delovni dan v mesecu?', 'ZPIZ navaja, da je izplačilo najpozneje zadnji delovni dan tekočega meseca. Uporabljamo objavljene datume: decembrsko izplačilo za leto 2026 je na primer določeno za torek, 29. decembra.'],
        ['Kdaj sta letni in zimski dodatek?', 'Zakon ju veže na junijsko in novembrsko pokojnino. Podrobnosti za leto 2027 so prikazane pod mesečnim pregledom. O osebni upravičenosti odloča ZPIZ.'],
        ['Kaj pomeni »najpozneje« v pregledu 2027?', 'Prikazan je zadnji delovni dan po slovenskem koledarju. ZPIZ lahko napove zgodnejši termin. Objavljeni datumi so vedno posebej označeni.'],
        ['Kaj se zgodi z opomniki, če se koledar spremeni?', 'Prenesena datoteka ICS je kopija objavljenega razporeda, ne naročnina. Po spremembi uradnega vira prenesite posodobljen koledar; pred uvozom preverite, kako vaš program obravnava obstoječe dogodke.']
      ]
    else
      [
        ['Kaj pomeni I. oziroma II. obdelava socialne pomoči?', 'Uradni plan navaja ločeni obdelavi in njuna datuma izplačila. Izberite ustrezno postavko iz svoje odločbe oziroma preverite pri pristojnem CSD; prikaz obeh terminov ne pomeni dveh izplačil za vsakega prejemnika.'],
        ['Ali prikazujete rok za oddajo vloge?', 'Ne. V celotni tabeli sta navedena interni rok za vnos na CSD in datum nakazila. Rok za svojo vlogo preverite v navodilih za izbrani prejemek.'],
        ['Zakaj se v planu za leto 2026 pojavi januar 2027?', 'Nakazilo za drugo obdelavo decembra 2026 je 5. januarja 2027. Enako se druga obdelava decembra 2027 izplača 3. januarja 2028. V iskalniku izberite mesec nakazila, v izvirnem načrtu pa mesec obdelave.'],
        ['Ali datum potrjuje mojo upravičenost ali uro nakazila?', 'Ne. Stran povzema objavljeni terminski plan. Vaš prejemek je odvisen od odločbe in obdelave zadeve; za svoj primer se obrnite na pristojni CSD. Ure priliva na bančni račun ne napovedujemo.']
      ]
    end
  end
end
