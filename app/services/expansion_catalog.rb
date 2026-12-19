# Explicit editorial registry: one useful canonical page per distinct intent.
# New paths enter the same Rails, search, sitemap and static publication pipeline.
class ExpansionCatalog
  REVIEWED_ON='2026-10-21'
  FIXED={
    '/'=>{title:'Slovenski koledar 2026–2030: prazniki in načrtovanje',description:'Slovenski koledar s prazniki, številkami tednov in osebnimi zapiski. Izberite leto med 2026 in 2030, mesec ali teden ter pripravite svoj koledar za tisk.'},
    '/mesecni-koledar/'=>{title:'Mesečni koledar za tiskanje: PDF in Excel',description:'Izberite leto in mesec, dodajte zapiske ter primerjajte postavitve mesečnega koledarja. Prenesite PDF ali pravi Excel XLSX s slovenskimi prazniki.'},
    '/tedenski-koledar/'=>{title:'Tedenski koledar in planer za tiskanje',description:'Tedenski koledar z izbiro datuma ali tedna ISO, slovenskimi prazniki in zapiski za vsak dan. Pripravite tedenski planer ter ga prenesite v PDF.'},
    '/odstevanje/'=>{title:'Odštevanje do datuma: prazniki in vaši dogodki',description:'Koliko dni je do izbranega datuma? Odštevajte do praznikov, šolskih počitnic ali svojega dogodka. Shranite seznam in prenesite datume v koledar ICS.'},
    '/nacrtovalnik-dopusta/'=>{title:'Načrtovalnik dopusta 2027–2030: prazniki in oddihi',description:'Načrtovalnik dopusta za Slovenijo. Poiščite najdaljši oddih ali razporedite dopust med praznike v letih 2027 do 2030. Izvozite načrt v koledar.'},
    '/solske-pocitnice/'=>{title:'Šolske počitnice 2026/2027 v Sloveniji',description:'Preverjeni datumi šolskih počitnic 2026/2027 v Sloveniji, regionalne razlike, pouk in povezave do uradnih virov. Pripravite svoj pregled počitnic.'},
    '/letni-casi/'=>{title:'Letni časi 2027–2030 v Sloveniji',description:'Kdaj se začnejo pomlad, poletje, jesen in zima? Preverite datume in ure enakonočij in solsticijev v Sloveniji ter jih primerjajte z meteorološkimi začetki.'},
    '/delovni-dnevi/'=>{title:'Delovni dnevi in ure 2026–2030 v Sloveniji',description:'Preverite število delovnih dni in mesečni fond ur v Sloveniji za leta 2026–2030. Izberite dneve in ure delovnika ter odštejte dela proste praznike.'},
    '/polna-luna/'=>{title:'Polna luna: naslednji datum in čas v Sloveniji',description:'Kdaj je naslednja polna luna? Točen trenutek v slovenskem času, odštevanje, datumi za leta 2026–2030 in brezplačen koledar ICS.'},
    '/mlaj/'=>{title:'Mlaj 2026–2030 v Sloveniji: datumi in prvi Lunin srp',description:'Kdaj je naslednji mlaj ali prazna luna? Preverite datume in ure v Sloveniji, oglejte si fotografije mlade Lune in ugotovite, kdaj poiskati prvi srp.'},
    '/lunine-mene/'=>{title:'Lunine mene 2026–2030: datumi, ure in fotografije',description:'Oglejte si vseh osem Luninih men. Preverite datume in ure mlaja, prvega krajca, polne lune in zadnjega krajca v Sloveniji. Natisnite pregled ali prenesite ICS.'},
    '/soncni-mrk/'=>{title:'Sončni mrk v Sloveniji: datumi in lokalna vidnost',description:'Sončni mrki 2026–2030: izberite slovensko mesto, preverite krajevni potek in vidnost nad obzorjem. Varno opazovanje, izračuni in koledar ICS.',family:'astronomy'},
    '/lunin-mrk/'=>{title:'Lunin mrk v Sloveniji: datumi, potek in vidnost',description:'Lunini mrki 2026–2030 v Sloveniji: začetek, maksimum, konec in vidnost za izbrano mesto. Lokalni čas, razlaga pojava in koledar za opazovanje.',family:'astronomy'},
    '/perzeidi/'=>{title:'Perzeidi v Sloveniji: opazovalne noči in razmere',description:'Načrtujte opazovanje Perzeidov: noči 12. in 13. avgusta, tema, mesečina in razmere za slovenska mesta. Razlaga rojev, pregled ter prenos ICS.',family:'astronomy'},
    '/orodja/'=>{title:'Koledarska orodja: planerji in kalkulatorji',description:'Poiščite slovenski koledar, odštevalnik, vpisne roke, kalkulator upokojitve in orodja za delo, šolo ter opazovanje neba.'},
    '/viri-in-metodologija/'=>{title:'Viri in metodologija: kako preverjamo koledarske podatke',description:'Kako Koledar365 izbira vire, ločuje uradne datume od izračunov ter obravnava spremembe. Časovni pas, opombe o slikah, popravki in odgovornost.'}
  }.freeze
  def self.pages
    FIXED.merge(EducationCalendar::PAGES.transform_values{|page|page.merge(family:'education')})
      .merge('/solski-urnik/'=>EducationCalendar::TIMETABLE.merge(family:'education'))
      .merge(GardenCalendar::PATH=>{title:GardenCalendar::TITLE,description:GardenCalendar::DESCRIPTION,family:'garden'})
      .merge(PaymentCalendar::PAGES.transform_values{|page|page.merge(family:'payments')})
      .merge(ShoppingGuides.pages)
      .merge(OccasionCatalog.pages)
      .merge(LocalTools.pages)
      .merge(SlovenianResources.pages)
  end
  def self.page(path) = pages[path]
  def self.apply!
    pages.each do |path,metadata|
      page=Page.find_or_initialize_by(path:path)
      page.assign_attributes(title:metadata.fetch(:title),description:metadata.fetch(:description),family:metadata[:family]||page.family||'information',status:'published')
      reviewed_on=if OccasionCatalog.pages.key?(path)
        OccasionCatalog.checked_on
      elsif LocalTools::PAGES.key?(path)
        LocalTools::CHECKED_ON
      elsif SlovenianResources::PAGES.key?(path)
        SlovenianResources::CHECKED_ON
      elsif PaymentCalendar::PAGES.key?(path)
        path == '/izplacila-socialnih-transferjev/' ? PaymentCalendar::SOCIAL_REVIEW : PaymentCalendar::REVIEWED_ON
      elsif ShoppingGuides.page(path)
        ShoppingGuides::CHECKED
      else
        REVIEWED_ON
      end
      page.metadata=(page.metadata||{}).merge('source_reviewed_on'=>reviewed_on,'editorial_registry'=>'advanced-calendar-expansion')
      hour=reviewed_on==REVIEWED_ON ? '17:00:00' : '12:00:00'
      page.updated_at=Time.iso8601("#{reviewed_on}T#{hour}Z") if page.changed?
      page.save! if page.changed?
    end
  end
  def self.image(path)
    return SlovenianSkyCalendar::COVER if path == SlovenianSkyCalendar::PATH
    return LunarPhaseGuide.hero if path == LunarPhaseGuide::PATH
    return LunarPhaseGuide.new_moon_hero if path == LunarPhaseGuide::NEW_MOON_PATH
    return ShoppingGuides.image(path) if ShoppingGuides.page(path)
    return GardenCalendar.image if path==GardenCalendar::PATH
    if PaymentCalendar.paths.include?(path)
      pension=PaymentCalendar.page(path).fetch(:kind)=='pension'
      return {'path'=>"/images/payments/#{pension ? 'pokojnine-2027':'socialni-transferji-2027'}.webp",'width'=>1440,'height'=>900,'alt'=>pension ? 'Izplačila pokojnin 2027: zakonski rok in stanje objave koledarja ZPIZ.' : 'Socialni transferji 2027 po mesecih. Otroški dodatek, štipendije, varstveni dodatek in obe obdelavi denarne socialne pomoči.','credit'=>'Koledar365'}
    end
    stem=case path
    when '/polna-luna/' then 'lunine-mene-slovenija'
    when '/soncni-mrk/' then 'soncni-mrk-slovenija'
    when '/lunin-mrk/' then 'lunin-mrk-slovenija'
    when '/perzeidi/' then 'perzeidi-opazovanje-slovenija'
    end
    return unless stem
    JSON.parse(Rails.root.join('data/astronomy/images.json').read).find{|row|row['stem']==stem}
  end
end
