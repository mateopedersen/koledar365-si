class SlovenianResources
  CHECKED_ON = '2026-12-12'.freeze
  HUB = '/socialni-prejemki/'.freeze
  BIRTH_RIGHTS = ['GOV.SI – Pravice ob rojstvu otroka', 'https://www.gov.si/teme/pravice-ob-rojstvu-otroka/'].freeze
  CHILD = ['GOV.SI – Otroški dodatek', 'https://www.gov.si/teme/otroski-dodatek/'].freeze
  SOCIAL = ['GOV.SI – Denarna in izredna socialna pomoč', 'https://www.gov.si/teme/denarna-socialna-pomoc/'].freeze
  ZRSZ = ['ZRSZ – Denarno nadomestilo', 'https://www.ess.gov.si/iskalci-zaposlitve/koraki-ob-izgubi-zaposlitve/denarno-nadomestilo/'].freeze
  FURS = ['FURS – Lestvica in olajšave za leto 2026', 'https://www.fu.gov.si/davki_in_druge_dajatve/podrocja/dohodnina/letna_odmera_dohodnine/'].freeze
  PAYMENTS = '/izplacila-socialnih-transferjev/'.freeze
  ANNUAL_TAX = '/kalkulator-dohodnine/'.freeze
  TAX_INDEX_SOURCE = ['Ministrstvo za finance – Uskladitev dohodnine 2027', 'https://www.gov.si/novice/2026-11-18-tudi-prihodnje-leto-75-odstotna-uskladitev-olajsav-in-dohodninske-lestvice/'].freeze
  TAX_RETURN_SOURCE = ['eDavki – Napoved za odmero dohodnine in rok', 'https://edavki.durs.si/EdavkiPortal/OpenPortal/CommonPages/Opdynp/PageD.aspx?category=napoved_za_dohodnino_fo'].freeze

  PAGES = {
    HUB => {
      name: 'Socialni prejemki', title: 'Socialni prejemki v Sloveniji: pravice, vloge in izplačila', icon: 'social-rights',
      description: 'Se je družini rodil otrok, je nekdo ostal brez dela ali vas je presenetil nujen izdatek? Izberite svojo okoliščino in poiščite obrazec, rok ter pregled izplačil za ustrezno pravico.',
      sections: [
        ['Ko se družini v istem mesecu rodi otrok in izteče pogodba o zaposlitvi', 'Na en list si zapišite datum rojstva in datum prenehanja zavarovanja tistega od staršev, ki mu je prenehala zaposlitev. Ob rojstvu najprej preverite, katere zahtevke sta že vključila v vlogo pri CSD. [Pomoč za opremo novorojenčka](/pomoc-ob-rojstvu-otroka/) je enkratna. Za mesečni [otroški dodatek](/otroski-dodatek/) preverite, od katerega meseca bo priznan.', 'Pri [nadomestilu za brezposelnost](/nadomestilo-za-brezposelnost/) se rok praviloma računa od prenehanja zavarovanja. Če se obdobje prekriva s starševskim dopustom ali nadomestilom, pri ZRSZ in CSD preverite vpliv na prijavo in izplačevanje. Dokler nimate odločb, ne seštevajte vseh prikazanih zneskov v pričakovani mesečni prihodek.'],
        ['Kateri organ je pristojen?', 'Center za socialno delo (CSD) obravnava družinske prejemke in socialno pomoč. Za nadomestilo za brezposelnost je pristojen ZRSZ, za pravice iz zdravstvenega zavarovanja pa ZZZS.'],
        ['Od vloge do nakazila v 2027', 'Po izbiri pravice najprej preverite obrazec in rok. V odločbi poiščite obdobje in znesek, ki sta vam bila priznana. V koledarju nakazil je za vsak mesec 2027 razvidno, ali je termin že objavljen.']
      ],
      sources: [['GOV.SI – Pravice in prejemki družine', 'https://www.gov.si/podrocja/druzina-otroci-in-zakonska-zveza/pravice-in-prejemki-druzine/'], SOCIAL],
      related: [PAYMENTS, '/izplacila-pokojnin/']
    },
    '/otroski-dodatek/' => {
      name: 'Otroški dodatek', title: 'Otroški dodatek 2026: lestvica in informativni izračun', icon: 'child-allowance',
      description: 'Za izračun otroškega dodatka prepišite iz odločbe povprečni mesečni dohodek na osebo z obema decimalkama. Pri več otrocih ponovite izračun za vsakega posebej in upoštevajte vrstni red iz odločbe.',
      metric: ['1328,28 €', 'Zgornja meja mesečnega dohodka na osebo'],
      calculator: :child, action: 'Ocenite dodatek za enega otroka',
      note: 'Lestvica za pravice od marca 2026. Vnesite dohodek na osebo po merilih CSD in vrstni red otroka, kot je naveden v odločbi. Prikazan je osnovni znesek brez povečanj.',
      sections: [
        ['Kaj spremeni en cent pri meji petega razreda?', 'Pri dveh osnovnošolcih in dohodku 711,12 € na osebo znaša skupni osnovni otroški dodatek po lestvici iz marca 2026 še 134,48 €. Pri 711,13 € je družina v šestem dohodkovnem razredu. Za prvega otroka osnovni znesek znaša 39,32 €, za drugega 49,21 €, skupaj 88,53 €.', 'Z zaokrožitvijo na 711 € bi v drugem primeru dodatek precenili za 45,95 € na mesec. V obeh primerih primerjamo zneske brez povečanj. Če za mlajšega otroka plačujete vrtec, preverite tudi [delež pri plačilu programa](/znizano-placilo-vrtca/), kjer je meja med razredoma enaka.'],
        ['Kdo lahko uveljavlja otroški dodatek?', 'Praviloma ga uveljavlja eden od staršev ali druga upravičena oseba za otroka do 18. leta, ki prebiva in dejansko živi v Sloveniji. CSD preveri materialni položaj družine in določi dohodkovni razred.'],
        ['Katero lestvico uporabiti?', 'Dohodkovne meje so enake za osnovno in srednjo šolo. V 7. in 8. razredu pa so zneski za srednješolce višji. Za prvega otroka v 7. razredu znaša osnovni dodatek 29,52 € oziroma 37,25 €, če obiskuje srednjo šolo.'],
        ['Prva vloga in spremembe', 'Prvo vlogo vložite na pristojnem CSD. Po rojstvu jo vložite v 30 dneh, če želite, da pravica velja od meseca rojstva. Spremembe, ki jih zahteva eUprava, sporočite CSD v osmih dneh.']
      ],
      sources: [CHILD, ['eUprava – Vloga za otroški dodatek', 'https://e-uprava.gov.si/si/podrocja/druzina-otroci-zakonska-zveza/pravice-prejemki-druzine/otroski-dodatek?lang=si']],
      related: [HUB, '/znizano-placilo-vrtca/', PAYMENTS]
    },
    '/pomoc-ob-rojstvu-otroka/' => {
      name: 'Pomoč ob rojstvu otroka', title: 'Pomoč ob rojstvu otroka 2026: znesek in roki', icon: 'birth-grant',
      description: 'Za državno pomoč ob rojstvu otroka lahko zaprosite že pred porodom. Ko se otrok rodi, rok preračunajte po datumu rojstva na potrdilu, tudi če ste si prvotni datum že označili na koledarju.',
      metric: ['441,60 €', 'Državna pomoč od 1. marca 2026'],
      calculator: :birth, action: 'Preverite koledarska datuma za vlogo',
      note: 'Vnesite predvideni datum poroda za prvi možni dan vloge. Če je otrok že rojen, vnesite še dejanski datum rojstva za izračun 60. dne po rojstvu.',
      sections: [
        ['Kaj se spremeni, če se otrok rodi šest dni prej?', 'Predvideni datum poroda je 15. junij 2027. Če od njega odštejete 60 dni, dobite petek, 16. aprila. Takrat lahko začnete uveljavljati državno pomoč. Če se otrok rodi 9. junija, je 60. dan po rojstvu 8. avgust. Pri računanju od prvotnega datuma bi dobili 14. avgust in bi vlogo lahko oddali prepozno.', 'Osmi avgust je leta 2027 nedelja. Za osebno oddajo si raje označite prejšnji teden in preverite uradne ure. Če ste pomoč že zahtevali z vlogo za [pravice ob porodu](/starsevski-dopust/), pred novo oddajo preberite potrdilo. Občino preverite posebej, saj potrdilo CSD ne dokazuje oddaje občinske vloge.'],
        ['Državna pomoč za opremo novorojenčka', 'Pomoč ob rojstvu je enkratni prejemek za nakup opreme za otroka. Pravico uveljavlja eden od staršev. Vlogo lahko povežete z vlogo za pravice ob rojstvu ali jo vložite samostojno pri pristojnem CSD.'],
        ['Vloga pred porodom ali po rojstvu', 'Državno pomoč lahko uveljavljate od 60 dni pred predvidenim porodom do 60 dni po rojstvu. Za zadnji dan je pomemben dejanski datum rojstva. Če se rok približuje, pri CSD preverite način oddaje.'],
        ['Občinska pomoč', 'Nekatere občine ponujajo še svoj prejemek. Za občinsko pomoč lahko veljajo drugačni pogoji glede prebivališča, znesek in rok. Na eUpravi poiščite svojo občino in preverite njen postopek.']
      ],
      sources: [BIRTH_RIGHTS, ['eUprava – Občinska pomoč ob rojstvu', 'https://e-uprava.gov.si/si/podrocja/drzava-druzba/storitve-obcin/zaprosite-za-pomoc-ob-rojstvu-otroka.html?lang=si']],
      related: [HUB, '/starsevski-dopust/', '/starsevski-dodatek/', '/otroski-dodatek/']
    },
    '/starsevski-dopust/' => {
      name: 'Starševski dopust in nadomestilo', title: 'Materinski, očetovski in starševski dopust v Sloveniji', icon: 'parental-leave',
      description: 'Vnesite predvideni datum poroda, nato izberite, koliko dni starševskega dopusta bosta starša prenesla drug na drugega. Skupaj lahko preverita, kdaj se začne materinski dopust in koliko dni ostane vsakemu.',
      metric: ['320 dni', 'Osnovni skupni starševski dopust obeh staršev'],
      calculator: :leave, action: 'Načrtujte dopust ob rojstvu',
      note: 'Običajen primer brez podaljšanj. Vsak starš ima po 160 dni starševskega dopusta. Od teh lahko drugemu prenese do 100 dni.',
      sections: [
        ['Kako se izide delitev 220 dni za mater in 100 za očeta?', 'Pri predvidenem porodu 15. aprila 2027 se materinski dopust praviloma začne 18. marca. Če ga mati koristi neprekinjeno 105 koledarskih dni, je 30. junij zadnji dan, saj se šteje tudi 18. marec. Ob običajnem nadaljevanju se starševski dopust začne 1. julija.', 'Če oče na mater prenese 60 od svojih 160 dni, jih njej ostane na voljo 220, njemu pa 100. Pri delitvi sta tako še vedno porabila skupaj 320 dni. Na [družinskem planerju](/druzinski-planer/) posebej označita 105 dni materinskega in 15 dni očetovskega dopusta, da jih pomotoma ne odštejeta od starševskega. Dejanski razpored uskladita s CSD in delodajalcema.'],
        ['Materinski in očetovski dopust', 'Materinski dopust praviloma začne teči 28 dni pred predvidenim porodom in traja 105 dni. Očetovski dopust traja 15 koledarskih dni. Vlogo zanj vložite po rojstvu, pravica pa se prizna z dnem vložitve.'],
        ['Kako si razdeliti starševski dopust?', 'Če oče materi prenese 100 dni, ima mati 260 dni, očetu pa ostane 60 neprenosljivih dni. Enako lahko mati prenese dneve očetu. Zaradi dvojčkov, nedonošenosti ali posebne nege lahko veljajo podaljšanja.'],
        ['Nadomestilo in rok za vlogo', 'Izhodišče je povprečna prispevna osnova v relevantnih 12 mesecih. Pri očetovskem in starševskem nadomestilu velja zgornja meja. Starševski dopust uredite skupaj z materinskim ali najpozneje 30 dni pred iztekom materinskega dopusta.']
      ],
      sources: [BIRTH_RIGHTS, ['eUprava – Vloga in delitev starševskega dopusta', 'https://e-uprava.gov.si/si/podrocja/druzina-otroci-zakonska-zveza/pravice-prejemki-druzine/starsevski-dopust?lang=si']],
      related: [HUB, '/pomoc-ob-rojstvu-otroka/', '/starsevski-dodatek/', '/druzinski-planer/']
    },
    '/starsevski-dodatek/' => {
      name: 'Starševski dodatek', title: 'Starševski dodatek 2026: znesek, trajanje in vloga', icon: 'parental-allowance',
      description: 'Če niste upravičeni do starševskega nadomestila, preverite, ali vam pripada starševski dodatek. Za mater, ki želi pravico uveljaviti od rojstva, sta pomembna predvideni datum poroda in dejanski rojstni dan otroka.',
      metric: ['507,43 €', 'Mesečni znesek od 1. marca 2026'],
      calculator: :parent, action: 'Preverite koledarska datuma za vlogo',
      note: 'Za priznanje od rojstva je pomembna vloga do 30. dne po rojstvu. Pred rojstvom se uporablja predvideni datum poroda.',
      sections: [
        ['Ali je dovolj, da je vloga oddana do konca naslednjega meseca?', 'Če je bil predvideni datum poroda 15. aprila 2027, lahko mati za starševski dodatek zaprosi že 16. marca. Denimo, da se je otrok rodil 31. marca. Trideseti dan po rojstvu je petek, 30. aprila. Če bi se rodil 24. marca, bi bil ta dan že 23. aprila. Čakanje na zadnji dan meseca bi v drugem primeru pomenilo izgubo dela obdobja.', 'Na potrdilu o oddaji poiščite ime pravice in datum. Za [enkratno pomoč ob rojstvu](/pomoc-ob-rojstvu-otroka/) teče daljši rok. Če ste pravočasno zaprosili samo zanjo, še ne pomeni, da ste pravočasno uveljavili tudi mesečni dodatek. Kadar pravico uveljavlja oče ali druga oseba, pri CSD preverite, od katerega dogodka se šteje rok.'],
        ['Razlika med dodatkom in nadomestilom', 'Dodatek je namenjen staršem, ki po rojstvu niso upravičeni do starševskega nadomestila, denimo nekaterim študentkam in nezaposlenim materam. Če ste bili v zadnjih treh letih zavarovani vsaj 12 mesecev, pri CSD posebej preverite možnost nadomestila brez dopusta.'],
        ['Trajanje pravice', 'V polnem obsegu dodatek traja 365 dni od rojstva. Praviloma ga sprva uveljavlja mati, po prvih 77 dneh ga lahko pod določenimi pogoji uveljavlja tudi oče. Drugačna ureditev je mogoča v posebnih okoliščinah.'],
        ['Kje oddati vlogo?', 'Vlogo obravnava CSD glede na materino stalno ali začasno prebivališče. Če jo oddate več kot 30 dni po rojstvu, se lahko obdobje prejemanja skrajša.']
      ],
      sources: [BIRTH_RIGHTS, ['eUprava – Vloga za starševski dodatek', 'https://e-uprava.gov.si/si/podrocja/druzina-otroci-zakonska-zveza/pravice-prejemki-druzine/starsevski-dodatek?lang=si']],
      related: [HUB, '/starsevski-dopust/', '/pomoc-ob-rojstvu-otroka/', PAYMENTS]
    },
    '/znizano-placilo-vrtca/' => {
      name: 'Znižano plačilo vrtca', title: 'Znižano plačilo vrtca: kalkulator po dohodkovnem razredu', icon: 'kindergarten-fee',
      description: 'Za oceno mesečnega plačila vrtca potrebujete veljavno ceno programa vašega oddelka in dohodkovni razred iz odločbe CSD. Primerjajte dva programa in preverite, kolikšen del spremembe cene nosijo starši.',
      metric: ['0–77 %', 'Delež staršev po dohodkovni lestvici'],
      calculator: :kindergarten, action: 'Ocenite mesečno plačilo za enega otroka',
      note: 'Uporabljeni so dohodkovni razredi iz leta 2026. Vnesite ceno iz cenika vrtca in dohodek na osebo po merilih CSD. Po potrebi izberite državno oprostitev za sorojenca. Občinski popusti in individualni obračuni niso vključeni.',
      sections: [
        ['Koliko več stane vrtec, če se program podraži za 40 €?', 'Pri programu za 600 € starši v petem razredu po lestvici za leto 2026 plačajo 35 % oziroma 210 €. Ob ceni 640 € znaša njihov delež 224 €. Če se razred ne spremeni, podražitev za starše znaša 14 € na mesec. Za otroka z oprostitvijo ta primer ne velja.', 'Če začne hkrati veljati nova odločba s 43-odstotnim deležem, pri ceni 640 € dobite 275,20 €. Od skupne razlike 65,20 € v tem primeru 14 € pojasni cena, preostalih 51,20 € pa sprememba razreda pri novi ceni. Na položnici posebej preverite še odbitke za odsotnost in morebitna občinska znižanja. Če se je spremenil tudi dohodek na osebo, z istim podatkom preverite še [višino otroškega dodatka](/otroski-dodatek/).'],
        ['Od cene programa do plačila', 'Cena programa se lahko razlikuje glede na vrtec, občino in starostno obdobje otroka. CSD določi dohodkovni razred, iz katerega se izračuna vaš delež.'],
        ['Več otrok v vrtcu', 'Če sta hkrati vključena dva otroka, so starši oproščeni plačila za mlajšega. Za tretjega in vsakega nadaljnjega otroka iz iste družine oprostitev velja tudi brez hkratne vključitve sorojenca. Pri vrtcu preverite še občinske ugodnosti in obračun ob odsotnosti.'],
        ['Kdaj urediti vlogo?', 'Vlogo praviloma vložite v mesecu pred vključitvijo otroka v vrtec. Uporabite vlogo za pravice iz javnih sredstev pri CSD in preverite, ali vaš vrtec sodeluje v javnem financiranju.']
      ],
      sources: [['GOV.SI – Lestvica za plačilo vrtca', 'https://www.gov.si/teme/znizano-placilo-vrtca/'], ['eUprava – Vloga za znižano plačilo', 'https://e-uprava.gov.si/si/podrocja/druzina-otroci-zakonska-zveza/vrtci-varovanje-otrok/znizano-placilo-vrtca?lang=si']],
      related: [HUB, '/otroski-dodatek/', '/solski-koledar/']
    },
    '/nadomestilo-za-brezposelnost/' => {
      name: 'Nadomestilo za brezposelnost', title: 'Nadomestilo za brezposelnost 2026: bruto zneski in vloga', icon: 'unemployment',
      description: 'Od plače pred izgubo zaposlitve do prvega nadomestila sta pomembna dva podatka. Preverite, kdaj vam je prenehalo zavarovanje in katero povprečno bruto osnovo bo uporabil ZRSZ. V izračunu so meje za leto 2026.',
      metric: ['30 dni', 'Običajni rok po prenehanju zavarovanja'],
      calculator: :unemployment, action: 'Primerjajte bruto znesek po mesecih',
      note: 'Informativni izračun za polno zavarovanje po osnovi in minimalni plači za leto 2026 (1481,88 €). Vrste prikazujejo zneske, če odločba pokriva ta mesec. Trajanja pravice ne določajo.',
      sections: [
        ['Kdaj višja plača ne zviša več nadomestila?', 'Pri osnovi 3000 € bi bilo 80 % v prvih treh mesecih 2400 € bruto. Za polni delovni čas pa je meja v tem obdobju leta 2026 enaka 130 % minimalne plače. Od 1481,88 € tako dobimo največ 1926,44 € bruto na mesec. Pri osnovi 3500 € bi bil rezultat enak.', 'Od četrtega do šestega meseca pri osnovi 3000 € dobite po 60-odstotnem izračunu 1800 €. Meja 110 % minimalne plače znesek zniža na 1630,07 € bruto. To vrstico uporabite le, če odločba zajema tudi četrti mesec. Za načrt gospodinjstva preverite še dejanski neto prejemek in morebitno [pomoč ob izrednih izdatkih](/denarna-socialna-pomoc/).'],
        ['Katere pogoje preveri ZRSZ?', 'Zavod preveri razlog prenehanja zaposlitve, zavarovalno dobo in druge pogoje. Običajno potrebujete vsaj 10 mesecev zavarovanja v zadnjih 24 mesecih. Za mlajše od 30 let lahko zadostuje šest mesecev.'],
        ['Katero osnovo vnesti?', 'Pri zaposlenem je izhodišče praviloma povprečna bruto plača v osmih mesecih pred mesecem brezposelnosti. Za mlajše od 30 let z dvema priznanima mesecema velja petmesečno obdobje. Meseci prejemanja nekaterih nadomestil se obravnavajo posebej.'],
        ['Prijava in vloga', 'Prijavite se v evidenco in oddajte vlogo praviloma v 30 dneh po prenehanju zavarovanja. Pozna oddaja lahko skrajša izplačevanje. ZRSZ pojasnjuje tudi okoliščine, v katerih rok začasno ne teče.']
      ],
      sources: [ZRSZ, ['ZRSZ – Uradni informativni kalkulator', 'https://www.ess.gov.si/iskalci-zaposlitve/koraki-ob-izgubi-zaposlitve/denarno-nadomestilo/informativni-kalkulator-denarnega-nadomestila/'], ['GOV.SI – Minimalna plača 2026', 'https://www.gov.si/teme/minimalna-placa/']],
      related: [HUB, '/kalkulator-place/', '/denarna-socialna-pomoc/']
    },
    '/bolnisko-nadomestilo/' => {
      name: 'Bolniško nadomestilo', title: 'Bolniško nadomestilo: kdo plača in kako preveriti obračun', icon: 'sick-pay',
      description: 'Če ste zboleli v soboto, število dni na bolniškem listu še ne pove, koliko ur bo na plačilni listi. Primerjajte obdobje odsotnosti s svojimi izmenami in preverite, kdaj strošek preide na ZZZS.',
      metric: ['31. delovni dan', 'Običajni prehod na breme ZZZS pri lastni bolezni'],
      sections: [
        ['Isti bolniški list, različno število ur', 'Vzemimo odsotnost od petka, 12. marca, do ponedeljka, 15. marca 2027, vključno. Sodelavka, ki dela od ponedeljka do petka po osem ur, je izpustila petek in ponedeljek, skupaj 16 ur. Sodelavec, ki je imel na [razporedu](/razpored-izmen/) tri osemurne izmene od petka do nedelje, je v istem času izpustil 24 ur. Oba sta bila odsotna štiri koledarske dni.', 'Na potrdilu najprej preverite obdobje, v evidenci delovnega časa pa seštejte ure, ki so bile predvidene od petka do ponedeljka. Če na plačilni listi najdete drugačen seštevek, pri delodajalcu preverite, ali je pri obračunu upošteval tudi zadnjo zamenjavo izmen.'],
        ['Lastna bolezen ali poškodba', 'Pri običajni neprekinjeni odsotnosti zaradi lastne bolezni ali poškodbe prvih 30 delovnih dni praviloma bremeni delodajalca. Od 31. delovnega dne breme praviloma preide na ZZZS. Če ste bili večkrat odsotni zaradi bolezni ali poškodbe zunaj dela, je pomembna tudi skupna meja 80 delovnih dni v koledarskem letu. Pri ponovitvi iste bolezni preverite še, ali je med odsotnostma minilo manj kot deset delovnih dni.'],
        ['Zakaj sta pomembni dve vrsti dni?', 'Pri vprašanju plačnika ZZZS navaja delovne dni. Pri odločanju o daljši zadržanosti zaradi bolezni pa se uporablja obdobje 30 koledarskih dni. Pri izmenskem delu upoštevajte svoj razpored in se o poteku staleža dogovorite z zdravnikom.'],
        ['Kaj preveriti na plačilni listi?', 'Pripravite razlog zadržanosti, datume iz potrdila, število ur odsotnosti, osnovo in odstotek nadomestila. Nega, izolacija in drugi primeri imajo drugačno ureditev, zato najprej potrdite razlog in plačnika pri delodajalcu ali ZZZS.']
      ],
      sources: [['ZZZS – Pogoji in prehod na zdravstveno zavarovanje', 'https://zavarovanec.zzzs.si/denarna-nadomestila/nadomestilo-place-med-zacasno-zadrzanostjo-od-dela/pogoji-ki-jih-je-potrebno-izpolnjevati/'], ['ZZZS – Vprašanja o osnovi in obračunu', 'https://zavarovanec.zzzs.si/pogosta-vprasanja-in-odgovori/zadrzanost-od-dela-in-nadomestilo-place/']],
      related: [HUB, '/kalkulator-delovnih-dni/', '/kalkulator-place/']
    },
    '/denarna-socialna-pomoc/' => {
      name: 'Denarna socialna pomoč', title: 'Denarna socialna pomoč in pomoč za ogrevanje: pogoji in vloga', icon: 'emergency-support',
      description: 'Ko CSD odobri izredno pomoč za račun ali nakup, si ob datumu nakazila označite še dva roka. Prvi velja za porabo denarja, drugi za predložitev dokazil. Za redno denarno socialno pomoč velja drugačen postopek.',
      metric: ['507,43 €', 'Osnovni znesek minimalnega dohodka od aprila 2026'],
      sections: [
        ['Kaj shraniti, če drva dobite v dveh dobavah?', 'Denimo, da vam je CSD za nakup drv odobril 300 €. Prvi račun znaša 180 €, drugi 120 €. Shranite oba računa in dokazili o plačilu. Na računu naj bo razvidno, kaj ste kupili. Že ob naročilu druge dobave se pozanimajte, ali bo prodajalec lahko izdal račun pravočasno.', 'Če bi izredno pomoč prejeli 14. decembra 2026, se 30 dni za namensko porabo izteče 13. januarja 2027, 45 dni za dokazila pa 28. januarja. Ob novi vlogi pred tem datumom dokazila oddajte že z njo. V [izračunu datumov](/datumski-kalkulator/) oba roka prištejte dnevu prejema, sicer bi pomotoma računali še 45 dni od nakupa.'],
        ['Redna pomoč za osnovne življenjske stroške', 'CSD presoja dohodek, družinske okoliščine, premoženje in druge pogoje. Osnovni znesek minimalnega dohodka je podlaga za izračun. Družinski cenzus je odvisen od sestave gospodinjstva in delovne aktivnosti posameznih članov.'],
        ['Izredna pomoč za drva ali poračun elektrike', 'Če izrednega stroška ne morete kriti sami, pri CSD preverite izredno denarno socialno pomoč. Med primeri so nakup drv za ogrevanje in poračun elektrike. V vlogi navedite namen in višino stroška ter pripravite račun ali predračun.'],
        ['Dokazila o porabi', 'Izredno pomoč porabite za odobren namen. eUprava določa rok za porabo po prejemu in rok za dokazila, zato shranite račun in preverite datume v odločbi. Za redno in izredno pomoč uporabite ustrezen obrazec.']
      ],
      sources: [SOCIAL, ['eUprava – Vlogi za redno in izredno pomoč', 'https://e-uprava.gov.si/si/podrocja/sociala-zdravje-smrt/socialne-pomoci/denarna-socialna-pomoc?lang=si']],
      related: [HUB, PAYMENTS, '/nadomestilo-za-brezposelnost/']
    },
    '/kalkulator-place/' => {
      name: 'Kalkulator bruto neto plače', title: 'Kalkulator plače 2026: bruto v neto v Sloveniji', icon: 'salary-slip',
      description: 'Za obračun od marca do decembra 2026 vnesite mesečno bruto plačo pri glavnem delodajalcu. Ob izračunu neto zneska posebej preverite prispevke, akontacijo in povračila stroškov na svojem izpisku.',
      metric: ['23,10 %', 'Prispevki delavca pred pavšalnim OZP'],
      calculator: :salary, action: 'Izračunajte neto plačo iz bruto zneska',
      note: 'Model velja za izplačila od marca do decembra 2026 pri glavnem delodajalcu v Sloveniji. Predpostavlja polni delovni čas, davčnega rezidenta in bruto znesek od 1521,62 € navzgor. Upošteva splošno olajšavo brez drugih olajšav, dodatkov ali povračil.',
      sections: [
        ['Zakaj je na računu več kot 1310,30 €?', 'Pri 2000 € bruto znašajo prispevki zaposlenega po posameznih stopnjah skupaj 462 €. Ko odštejete še obvezni zdravstveni prispevek 39,36 € in mesečno splošno olajšavo 462,66 €, dobite 1035,98 € davčne osnove. V tem primeru brez drugih olajšav je akontacija 188,34 €. Neto plača je 2000 € manj 462 €, 39,36 € in 188,34 €, torej 1310,30 €.', 'Če vam je delodajalec hkrati nakazal še 120 € za prehrano in 48 € za prevoz brez dodatne obdavčitve, se na računu pokaže 1478,30 €. Za primerjavo poiščite na plačilni listi postavko neto plače. Če se je med letom spreminjala, uporabite [letni seštevek plač in prispevkov](/kalkulator-dohodnine/).'],
        ['Kako nastane neto plača?', 'Od bruto plače odštejemo prispevke zaposlenega, vključno s prispevkom za dolgotrajno oskrbo, ter obvezni zdravstveni prispevek. Po splošni olajšavi se od preostale osnove izračuna akontacija dohodnine po mesečni lestvici FURS.'],
        ['Kaj primerjati s plačilno listo?', 'Neto plača in nakazilo na račun se lahko razlikujeta zaradi prevoza, prehrane, poračunov ali drugih postavk. Pri plači pod najnižjo prispevno osnovo se del prispevkov od razlike razporedi drugače. Za tak obračun se obrnite na računovodstvo.'],
        ['Mesečna akontacija in letni obračun', 'Mesečna akontacija je plačilo med letom. FURS letno odmero opravi iz skupnih dohodkov in priznanih olajšav. Če uveljavljate otroka ali imate več izplačevalcev, je lahko vaš rezultat drugačen.']
      ],
      sources: [FURS, ['SPOT – Prispevki pri pogodbi o zaposlitvi', 'https://spot.gov.si/sl/poslovanje/zaposlovanje-in-delovno-razmerje/socialna-varnost-in-zavarovanja/'], ['ZZZS – OZP in obdobje veljavnosti', 'https://zavezanec.zzzs.si/prispevki-za-obvezno-zdravstveno-zavarovanje/obvezni-zdravstveni-prispevek/'], ['FURS – Najnižja osnova prispevkov', 'https://www.fu.gov.si/novica/najnizja_osnova_za_obracun_prispevkov_za_socialno_varnost_za_osebe_v_delovnem_razmerju_1-16145/']],
      related: [ANNUAL_TAX, '/kalkulator-ddv/', '/davcni-koledar/', '/delovni-dnevi/', '/nadomestilo-za-brezposelnost/']
    },
    ANNUAL_TAX => {
      name: 'Letni izračun dohodnine', title: 'Izračun dohodnine in neto plače za leti 2026 in 2027', icon: 'annual-tax',
      description: 'Plače, ki ste jih prejeli leta 2026, boste s FURS poračunali leta 2027. Iz letnih povzetkov prepišite bruto plače, prispevke in akontacijo, da vidite razliko med že plačanim davkom in letno odmero.',
      metric: ['+6,225 %', 'Napovedana uskladitev olajšav in mej razredov za 2027'],
      calculator: :annual_tax, action: 'Izračunajte letni neto po dohodnini',
      note: 'Za slovenskega davčnega rezidenta z rednimi plačami. Leta izberite po letu prejema plač. Za 2026 velja objavljena letna lestvica. Izračun 2027 je projekcija po sprejeti uskladitvi, do objave dokončnih vrednosti FURS. Prispevke in akontacijo vnesite po obračunih, za načrt pa po lastni oceni.',
      sections: [
        ['Ob menjavi službe seštejte oba povzetka', 'Pri prvem delodajalcu ste prejeli 12000 € bruto in pri drugem 18000 €. V izračun za leto 2026 vnesite 30000 € bruto, na primer 7400 € vseh obveznih prispevkov zaposlenega z OZP in 3500 € že odtegnjene dohodnine. Če poleg splošne olajšave 5551,93 € ne uveljavljate drugih olajšav in ste imeli samo te plače, ostane 17048,07 € davčne osnove.', 'Za prvih 9721,43 € osnove je davek 1555,43 €, za preostalih 7326,64 € pa 1904,93 €. Razlika med akontacijo in odmero 3460,36 € pomeni 39,64 € predvidenega vračila. Letni neto po poračunu znaša 19139,64 €. Vračila ne prištevajte še enkrat. Če ste olajšavo za otroka uveljavljali le del leta, preverite mesece in [rok za spremembo](/davcni-koledar/).'],
        ['Kako izračunamo letni neto?', 'Od letnih bruto plač odštejemo plačane obvezne prispevke zaposlenega, vključno z OZP. Pri odmeri dohodnine nato upoštevamo splošno in morebitne vnesene dodatne olajšave. Letni neto je bruto, zmanjšan za prispevke in končno dohodnino. Olajšave zmanjšajo davčno osnovo.'],
        ['Kaj vnesti iz povzetka plač?', 'Seštejte plače, izplačane v izbranem letu, ter obvezne prispevke in že odtegnjeno akontacijo. Če ste imeli enako bruto plačo vseh 12 izplačil, je letni bruto 12-kratnik te plače. Prevoz, prehrano, regres, poslovno uspešnost in druge vire obravnavajte posebej.'],
        ['Kdaj FURS poračuna dohodnino?', 'Plače, prejete v 2026, se odmerjajo v 2027, plače iz 2027 pa v 2028. Če do 15. junija naslednjega leta nimate informativnega izračuna, pri FURS preverite, ali je bil izdan. Če ni bil, eDavki navajajo rok za napoved do 31. julija.'],
        ['Kako prejmem vračilo ali plačam razliko?', 'FURS vračilo po dokončnem informativnem izračunu nakaže na bančni račun. Morebitni zapadli dolg se lahko pobota. Če imate doplačilo, znesek in rok preverite v eDavkih ali na plačilnem nalogu, priloženem izračunu.']
      ],
      sources: [TAX_INDEX_SOURCE, FURS, TAX_RETURN_SOURCE, ['FURS – Informativni izračun, vračilo in doplačilo', 'https://www.fu.gov.si/zivljenjski_dogodki_prebivalci/informativni_izracun_dohodnine/'], ['FURS – Olajšava za vzdrževane družinske člane', 'https://www.fu.gov.si/zivljenjski_dogodki_prebivalci/vzdrzevani_druzinski_clani/']],
      related: ['/kalkulator-place/', '/davcni-koledar/', '/kalkulator-ddv/', HUB]
    },
    '/kalkulator-ddv/' => {
      name: 'Kalkulator DDV', title: 'Kalkulator DDV: izračun neto in bruto cene v Sloveniji', icon: 'vat-receipt',
      description: 'Izračunajte, koliko DDV je že v ceni, ali pa prištejte davek znesku ponudbe. Račun z več stopnjami najprej razdelite po postavkah in za vsako izberite svojo stopnjo.',
      metric: ['22 %', 'Splošna stopnja DDV v Sloveniji'],
      calculator: :vat, action: 'Dodajte ali izločite DDV',
      note: 'Izberite stopnjo za obdavčljivo dobavo v Sloveniji. Kalkulator preračuna eno postavko in rezultat zaokroži na cente.',
      sections: [
        ['Na računu sta dve stopnji. Kako preveriti skupni DDV?', 'Na prvem delu računa piše 244 € z vključenim 22-odstotnim DDV, na drugem 54,75 € z vključenim 9,5-odstotnim DDV. Pri obeh izberite izločitev davka. Pri prvem znesku delite z 1,22 in dobite 200 € osnove ter 44 € davka. Pri drugem delite z 1,095 in dobite 50 € osnove ter 4,75 € davka.', 'Seštevek osnov je 250 €, DDV znaša 48,75 €, za plačilo je 298,75 €. Če bi vseh 298,75 € delili z 1,22, bi dobili prenizko osnovo. Pri računu s popustom za izhodišče vzemite zneske po popustu, pri razliki enega centa pa preverite, ali je prodajalec zaokroževal posamezne vrstice ali seštevek po stopnji. Pri nakupu po spletu nato [primerjajte skupni znesek z dostavo](/pomembni-dnevi/kibernetski-ponedeljek/).'],
        ['Cena brez DDV in cena z DDV', 'Pri dodajanju davka pomnožite neto ceno s stopnjo. Pri izločanju DDV bruto ceno delite z 1 plus stopnja in od bruto zneska odštejte osnovo.'],
        ['Katero stopnjo izbrati?', 'Poleg splošne stopnje veljata nižja stopnja 9,5 % za določeno blago in storitve ter posebna nižja stopnja 5 % za določene publikacije. Uvrstitev konkretne dobave preverite pri FURS.'],
        ['Več postavk in zaokroževanje', 'Na računu z različnimi stopnjami najprej ločite davčne osnove po stopnjah. Seštevek posamično zaokroženih postavk se lahko za cent razlikuje od zneska, zaokroženega na ravni skupne osnove.']
      ],
      sources: [['FURS – Davek na dodano vrednost', 'https://www.fu.gov.si/davki_in_druge_dajatve/podrocja/davek_na_dodano_vrednost_ddv/'], ['FURS – Primeri stopenj DDV', 'https://www.fu.gov.si/zivljenjski_dogodki_prebivalci/nakup_prek_spleta_iz_tretjih_drzav']],
      related: ['/kalkulator-place/', '/davcni-koledar/']
    },
    '/predloge-urnikov/' => {
      name: 'Predloge urnikov za tiskanje', title: 'Predloge urnikov za tiskanje: delovni, šolski in tedenski', icon: 'schedule-templates', checked_on: '2026-11-23',
      description: 'Delovni razpored ima sedem dni, šolski urnik pet, tedenski planer pa vrstice za posamezne dele dneva. Izberite postavitev in jo z datumi ali brez njih natisnite na ležeči list A4.',
      sections: [
        ['Delovni razpored za izmene', 'Sedem stolpcev pokriva tudi konec tedna. V vrstico izmene napišite ime in predvidene ure, spremembe pa v opombe. Če se izmena konča po polnoči, pripišite datum konca ali »naslednji dan«. Za ponavljajoče se cikle uporabite [izračun razporeda izmen](/razpored-izmen/).'],
        ['Šolski urnik za ročni vpis', 'List zajema ponedeljek do petka in do osem učnih ur na dan. Pod predmet vpišite učilnico. Če želite ob predmetu shraniti tudi uro začetka ali pozneje popraviti urnik, odprite [urejevalnik šolskega urnika](/solski-urnik/).'],
        ['Tedenski planer po delih dneva', 'Jutro, dopoldne, popoldne in večer imajo ločene vrstice. Najprej vnesite obveznosti s točno uro, nato opravila razporedite po prostih blokih. Za vnos zapiskov pred tiskanjem ali prikaz praznikov uporabite [tedenski koledar z zapiski](/tedenski-koledar/).']
      ],
      sources: [
        ['ISO 216 – mere papirja A4', 'https://committee.iso.org/standard/36631.html'],
        ['Google Chrome – tiskanje in shranjevanje v PDF', 'https://support.google.com/chrome/answer/1069693?hl=sl']
      ],
      related: ['/razpored-izmen/', '/solski-urnik/', '/tedenski-koledar/', '/koledar-za-tiskanje/']
    },
    '/astronomski-koledar/' => {
      name: 'Astronomski koledar', title: 'Astronomski koledar 2026–2030 za Slovenijo', icon: 'sky-calendar',
      description: 'Astronomski dogodki v Sloveniji 2026–2030. Poiščite polno luno, mlaj, Sončev ali Lunin mrk, solsticij, enakonočje in opazovalne noči Perzeidov.',
      sources: [
        ['USNO – datumi in ure Luninih men', 'https://aa.usno.navy.mil/data/MoonPhases'],
        ['USNO – enakonočja in solsticiji', 'https://aa.usno.navy.mil/data/Earth_Seasons'],
        ['NASA – katalog Sončevih mrkov 2021–2030', 'https://eclipse.gsfc.nasa.gov/SEdecade/SEdecade2021.html'],
        ['NASA – katalog Luninih mrkov 2021–2030', 'https://eclipse.gsfc.nasa.gov/LEdecade/LEdecade2021.html'],
        ['International Meteor Organization – koledar meteorskih rojev', 'https://www.imo.net/calendar/']
      ],
      related: ['/lunine-mene/', '/letni-casi/', '/soncni-vzhod-in-zahod/', '/dolzina-dneva/']
    }
  }.freeze

  FAMILY_PATHS = %w[/otroski-dodatek/ /pomoc-ob-rojstvu-otroka/ /starsevski-dopust/ /starsevski-dodatek/ /znizano-placilo-vrtca/].freeze
  SUPPORT_PATHS = %w[/nadomestilo-za-brezposelnost/ /bolnisko-nadomestilo/ /denarna-socialna-pomoc/].freeze
  SEARCH_TERMS = {
    HUB => 'socialni prejemki socialni transferji pravice iz javnih sredstev vloga CSD',
    '/otroski-dodatek/' => 'izračun otroškega dodatka koliko znaša otroški dodatek dohodkovni razred',
    '/starsevski-dodatek/' => 'višina starševskega dodatka študentka brezposelna porodniška',
    '/nadomestilo-za-brezposelnost/' => 'izračun nadomestila za brezposelnost koliko znaša nadomestilo na zavodu',
    '/starsevski-dopust/' => 'porodniška porodniški dopust očetovski dopust',
    '/pomoc-ob-rojstvu-otroka/' => 'enkratna pomoč novorojenček',
    '/znizano-placilo-vrtca/' => 'subvencija vrtca plačilo cena oprostitev',
    '/denarna-socialna-pomoc/' => 'izredna denarna socialna pomoč drva ogrevanje poračun elektrike',
    '/bolnisko-nadomestilo/' => 'bolniška bolniški stalež',
    '/kalkulator-place/' => 'bruto neto plača prispevki akontacija dohodnine',
    ANNUAL_TAX => 'dohodnina 2027 2026 letni bruto neto letna plača odmera dohodnine vračilo doplačilo dohodnine davčna lestvica olajšava',
    '/kalkulator-ddv/' => 'izračun davka na dodano vrednost',
    '/predloge-urnikov/' => 'predloga urnika delovni urnik šolski urnik tedenski planer za tiskanje',
    '/astronomski-koledar/' => 'astronomski dogodki opazovanje neba lunine mene polna luna mlaj sončev mrk sončni mrk lunin mrk enakonočje solsticij perzeidi meteorski roj'
  }.freeze

  def self.pages
    PAGES.transform_values { |page| page.slice(:title, :description).merge(family: 'slovenian_resource') }
  end

  def self.tool_rows(paths)
    paths.map do |path|
      page = PAGES.fetch(path)
      [path, page.fetch(:name), page.fetch(:icon), page.fetch(:description)]
    end
  end
end
