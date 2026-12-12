class PageMetadata
  # Describe the actual tool/data on a page; do not append lists of SEO keywords.
  def self.description(page, year:)
    if (example = PlanningNotebook.annual_case(page.path))
      return example.first
    end
    if page.path.match?(%r{\A/(?:pomembni-dnevi|prazniki|letni-casi)/[a-z0-9-]+/\z})
      entry = TopicContent.opening(page.path.split('/').last)
      return entry.fetch('lead') if entry
    end
    collection_description = CalendarCollectionEditorial.description(page)
    return collection_description if collection_description

    if (lead = EditorialCatalog.notes.dig(page.path, 'lead'))
      return lead
    end
    return 'Tedenski koledar od ponedeljka do nedelje. Izberite datum ali teden ISO, preverite dela proste dni v Sloveniji, dodajte dnevne zapiske in prenesite PDF.' if page.path == '/tedenski-koledar/'
    return 'Izberite mesec od 2026 do 2030, preverite slovenske dela proste dni in dodajte zapiske. Prenesite mesečni koledar v PDF ali urejajte datume v Excelu.' if page.path == '/mesecni-koledar/'
    return 'V kateri teden ISO spada datum ob novem letu? Izračunajte številko in leto tedna ter preberite datum ponedeljka in nedelje, ki mu pripadata.' if page.path=='/stevilka-tedna/'
    return 'Kateri dan v letu je 1. julij? Leta 2027 je to 182. dan, leta 2028 pa 183. Vnesite datum in dobili boste tudi število dni, ki ostanejo do silvestrovega.' if page.path=='/dan-v-letu/'
    return 'Od kod je datum v koledarju in kdaj ga spremenimo? Pojasnjujemo, kako izbiramo primarne vire, označimo nepotrjene termine ter ločimo izračun od uradne objave. Opisani so tudi uporaba avtomatizacije, jezikovni pregled in popravki.' if page.path=='/uredniska-politika/'
    return 'Družinski planer za dogodke, opravila, člane družine in nakupovalni seznam. Načrte shranite v tem brskalniku, natisnite ali izvozite v koledar ICS.' if page.path=='/druzinski-planer/'
    if page.path.match?(%r{\A/delovni-dnevi/20\d{2}/})
      month = page.month
      count = CalendarEngine.working_days(Date.new(year,month || 1,1), Date.new(year,month || 12,-1)).fetch(:working_days)
      period = month ? "#{CalendarEngine::MONTHS[month-1].capitalize} #{year}" : "Leto #{year}"
      action = month ? 'Prilagodite urnik in prenesite svoj mesečni razpored CSV.' : 'Preverite izračun po mesecih in izberite svoj urnik.'
      return "#{period} v Sloveniji. Pri delu od ponedeljka do petka je fond #{count} dni oziroma #{count * 8} ur pri osemurnem delovniku. #{action}"
    end
    return ExpansionCatalog.page(page.path).fetch(:description) if ExpansionCatalog.page(page.path)
    return ClockChangeSchedule::DESCRIPTION if page.path=='/premik-ure/'
    return 'Izdelajte svoj letni ali mesečni koledar s fotografijami, logotipom in dogodki. Uvozite ICS ali CSV, shranite projekt ter prenesite PDF, PNG ali SVG.' if page.path=='/ustvari-koledar/'
    return 'Pogoji uporabe Koledar365 pojasnjujejo rabo koledarjev in orodij, navajanje virov, avtorske pravice, omejitve podatkov ter prijavo napak.' if page.path=='/pogoji-uporabe/'
    return 'Preberite današnji horoskop za vseh 12 znamenj zodiaka. Izberite znamenje za dnevni zapis o ljubezni, delu in počutju ali izračunajte ascendent.' if page.path == '/horoskop/'
    sign_editorial = HoroscopeGuide.editorial_for_path(page.path)
    return sign_editorial.fetch('description') if sign_editorial
    return page.description if page.description.present?
    path = page.path
    fixed = JSON.parse(Rails.root.join("data/page_descriptions_sl.json").read)
    return fixed[path] if fixed.key?(path)
    period = page.month ? "#{CalendarEngine::MONTHS.fetch(page.month - 1)} #{year}" : year.to_s
    topic = TopicContent.find(path.split("/").last)
    return topic.split(/(?<=[.!?])\s+(?=[[:upper:]])/).first(2).join(" ") if topic

    case path
    when %r{\A/koledar/}
      "Slovenski koledar za #{period}: datumi, številke tednov ISO in označeni dela prosti dnevi. Izberite prikaz ter prenesite koledar za tiskanje."
    when %r{\A/lunin-koledar/}
      "Lunine mene za #{period}: mlaj, prvi krajec, polna luna in zadnji krajec. Natančni trenutki v slovenskem času iz podatkov USNO."
    when %r{\A/delovni-dnevi/}
      "Delovni dnevi in ure za #{period} v Sloveniji. Pregled po mesecih upošteva ponedeljek–petek, osemurni delovnik in z zakonom določene dela proste dneve."
    when %r{\A/podaljsani-vikendi/}
      "Podaljšani vikendi #{year} v Sloveniji: primerjajte praznike, porabljene dni dopusta in skupno dolžino oddiha."
    when %r{\A/prazniki/}
      "Prazniki v Sloveniji za leto #{year}, z datumi in dnevi v tednu. Jasna ločitev državnih praznikov in z zakonom določenih dela prostih dni."
    when %r{\A/pomembni-dnevi/}
      "Pomembni dnevi za #{period}: slovensko izročilo, mednarodni dnevi in obeležitve. Preverite datume, pravni status in izvirne vire."
    when %r{\A/solske-pocitnice/}
      "#{page.title}: objavljeni datumi in regionalne razlike po uradnem šolskem koledarju. Nepotrjeni termini so posebej označeni."
    when %r{\A/soncni-vzhod-in-zahod/}
      "#{page.title}: izberite datum in izračunajte krajevni čas vzhoda, zahoda ter dolžino dneva."
    when %r{\A/horoskop/}
      "#{page.title}. Preberite razvedrilno besedilo z datumom objave. Če današnje besedilo še ni objavljeno, je to jasno označeno."
    else
      page.description.presence || "#{page.title} – podatki, navodila in povezave za načrtovanje v Sloveniji."
    end
  end

  def self.name_description(person)
    "Koledar z imenom #{person.exact} za leta 2027–2030: 15 predlog PDF in slike, izbira barv in podatki o pogostosti imena iz zbirke SURS."
  end
end
