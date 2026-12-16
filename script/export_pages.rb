require_relative '../config/environment'
require 'nokogiri'
require 'fileutils'
require 'digest'
require 'open3'
require_relative '../lib/svg_asset_references'
require_relative '../lib/publication_revisions'
require_relative '../lib/advertising_routes'
ENV['OPERATOR_CONTACT']='koledar365@gmail.com'
out=Rails.root.join(ENV.fetch('STATIC_OUT','site'));FileUtils.mkdir_p(out)
partial=ENV['STATIC_ONLY']&.split(',')
revision_path=out.join('page-revisions.json')
previous_revisions=revision_path.file? ? JSON.parse(revision_path.read) : {}
revisions={}
revision_time=Time.now.utc
unless partial
 # Retire removed name-day and name-calendar pages plus their public preview fragments.
 %w[koledar-z-imenom imena free/names sitemap-names.xml godovi].each { |relative| FileUtils.rm_rf(out.join(relative)) }
 # These generated atlases and photo variants must mirror their source directories.
 # Retaining superseded variants would eventually exceed the Pages Free file limit.
 PublicPagePolicy::REDIRECTS.each_key { |path| FileUtils.rm_rf(out.join(path.delete_prefix('/'))) }
 %w[lunar/atlas images/responsive images/blog].each { |relative| FileUtils.rm_rf(out.join(relative)) }
 FileUtils.cp_r(Rails.root.join('public/.'),out)
end
SvgAssetReferences.materialize_fingerprinted_assets!(Rails.root.join('public'),out)
FileUtils.mkdir_p(out.join('free/views/home'))
FileUtils.mkdir_p(out.join('delovni-listi'))
EditorialCatalog.articles.each_key do |slug|
  csv_path = EditorialCatalog.worksheet_path(slug).delete_prefix('/')
  out.join(csv_path).binwrite(EditorialCatalog.worksheet_csv(slug))
end
FileUtils.cp_r(Rails.root.join('cloudflare/free/.'),out.join('free'))
FileUtils.rm_f(out.join('free/README.md'))
# Keep only the current browser adapter; old fingerprints can retain retired page logic.
Dir[out.join('free/client-*.js')].each { |file|FileUtils.rm_f(file) }
client_asset="client-#{Digest::SHA256.file(out.join('free/client.js')).hexdigest[0,16]}.js"
FileUtils.cp(out.join('free/client.js'),out.join('free',client_asset))
session=ActionDispatch::Integration::Session.new(Rails.application);session.host!('localhost')
assets=nil;processed=[];style_sets={}
transform=lambda do |body,path,indexable:true|
 doc=Nokogiri::HTML(body)
 sources=doc.css('script[src]').map { |node|node['src'] }
 kept_scripts=doc.css('script[type="module"][src],script[data-static-keep][src]').map { |node|node['src'] }
 assets||={scripts:sources.reject { |src|kept_scripts.include?(src)||src.include?('holidays-')||src.include?('city_card-')||src.include?('vacation-')||src.include?('countdown-')||src.start_with?('/studio/','/horoscope/','/premik-ure/')||src.split('?',2).first=='/school/experience.mjs'||src.split('?',2).first=='/lunar/calendar.mjs' },holidays:ApplicationController.helpers.asset_path('holidays.js'),vacation:ApplicationController.helpers.asset_path('vacation.js'),countdown:ApplicationController.helpers.asset_path('countdown.js'),shift:ApplicationController.helpers.asset_path('shift_schedule.js')}
 doc.css('script[src]').each { |script|src=script['src'];script.remove unless kept_scripts.include?(src)||src.include?('city_card-')||src.include?('sun-')||src.start_with?('/studio/','/horoscope/','/premik-ure/')||src.split('?',2).first=='/school/experience.mjs' }
 doc.css('meta[name="csrf-token"],meta[name="csrf-param"],meta[name="csp-nonce"],meta[http-equiv="Content-Security-Policy"],input[name="authenticity_token"]').remove
 if doc.at_css('[data-lunar]')
   lunar_script=Nokogiri::XML::Node.new('script',doc);lunar_script['type']='module';lunar_script['src']='/lunar/calendar.mjs?v=20261122';doc.at_css('head').add_child(lunar_script)
 end

 doc.css('[nonce]').each { |node|node.remove_attribute('nonce') }
 # One cached stylesheet on internal pages; the home screen renders immediately
 # with its complete CSS in the document, before any image or script completes.
 links=doc.css('link[rel="stylesheet"][href^="/"]')
 unless links.empty?
  key=links.map { |node|node['href'] }.join('|')
  styles=style_sets[key] ||= begin
   source=links.map { |node|out.join(node['href'].split('?',2).first.delete_prefix('/')).read }.join("\n")
   compact,error,status=Open3.capture3(ENV.fetch('NODE_BIN','node'),Rails.root.join('script/minify_css.mjs').to_s,stdin_data:source)
   raise "CSS compilation failed: #{error}" unless status.success?
   compact
  end
  if path=='/'
   style=Nokogiri::XML::Node.new('style',doc);style['data-page-styles']='home';style.content=styles;links.first.add_previous_sibling(style)
  else
   css_path="/assets/web-#{Digest::SHA256.hexdigest(styles)[0,16]}.css"
   out.join(css_path.delete_prefix('/')).write(styles) unless out.join(css_path.delete_prefix('/')).exist?
   link=Nokogiri::XML::Node.new('link',doc);link['rel']='stylesheet';link['href']=css_path;links.first.add_previous_sibling(link)
  end
  links.each(&:remove)
 end
 # Keep the existing Ruby renderer as the source of truth for both content and UI.
 # Discover the small interactive scripts during HTML parsing, without an extra
 # assets.json round trip or a serial module dependency waterfall.
 page_assets=assets
 if path=='/druzinski-planer/'
  family_scripts=sources.select { |src|src.include?('/family_planner') }
  page_assets=assets.merge(scripts:(assets[:scripts]+family_scripts).uniq)
elsif path=='/kalkulator-delovnih-dni/' || path.start_with?('/delovni-dnevi/')
  workdays_scripts=sources.select { |src|src.match?(%r{(?:\A|/)workdays-[^/]+\.js(?:\?.*)?\z}) }
  page_assets=assets.merge(scripts:(assets[:scripts]+workdays_scripts).uniq)
elsif path=='/solski-urnik/'
  student_scripts=sources.select { |src|src.match?(%r{(?:\A|/)student_timetable(?:_core)?-[^/]+\.js(?:\?.*)?\z}) }
  page_assets=assets.merge(scripts:(assets[:scripts]+student_scripts).uniq)
 end
 config=Nokogiri::XML::Node.new('script',doc);config['type']='application/json';config['id']='k365-static-config';config.content=JSON.generate(page_assets);doc.at_css('head').add_child(config)
 (page_assets[:scripts]+[assets[:holidays]]+(doc.at_css('[data-vacation-planner]') ? [assets[:vacation]] : [])+(doc.at_css('[data-countdown-root]') ? [assets[:countdown]] : [])+(doc.at_css('#shift-form') ? [assets[:shift]] : [])).each do |src|
  next if src==assets[:holidays]&&!doc.at_css('#holiday-filters')
  preload=Nokogiri::XML::Node.new('link',doc);preload['rel']='preload';preload['as']='script';preload['href']=src;doc.at_css('head').add_child(preload)
 end
 # Static pages have no POST route. Only enable local calculations once the client is ready.
 local_forms = doc.css('form[action="/izracun/"]')
 local_forms.each do |form|
  form.remove_attribute('action')
  form['data-local-calculation']=''
  form['inert']=''
 end
 if local_forms.any?
  local_forms.first.add_previous_sibling('<noscript><p>Za izračun v brskalniku omogočite JavaScript. Datumi in drugi podatki, ki jih vnesete v obrazec, ostanejo v tej napravi.</p></noscript>')
 end
 # Internal navigation goes directly to the consolidated destination.
 doc.css('a[href]').each do |node|
  href=node['href']; clean=href.split(/[?#]/,2).first
  destination=clean.start_with?('/') ? PublicPagePolicy.redirect(clean) : nil
  node['href']=destination if destination
 end
 %w[catalog-match.js date-context.js].each do |src|
  preload=Nokogiri::XML::Node.new('link',doc);preload['rel']='modulepreload';preload['href']="/free/#{src}";doc.at_css('head').add_child(preload)
 end
 doc.at_css('meta[name=robots]')['content']=indexable ? 'index, follow, max-image-preview:large':'noindex, follow'
 # Public previews are a clearly marked sample; the private preview uses the same Ruby renderer locally.
 doc.css('[data-preview-design]').each do |node|
   design=node['data-preview-design'];node['src']="/free/samples/#{design}.png";node['data-static-preview']=node['src']
   design_name=PrintCatalog.designs.find { |row| row['id']==design }&.fetch('name_sl',design) || design
   node['alt']="Vzorec postavitve »#{design_name}«. Za svoje obdobje in vnose odprite Moj predogled."
 end
 doc.css('.design-section > p.muted').each { |node|node.content='Sličica prikazuje vzorec postavitve. »Moj predogled« pripravi izbrano obdobje in vaše vnose na tej napravi. PDF vsebuje vektorsko besedilo. Slike imajo ločljivost 600 ppi pri izbrani velikosti papirja. Pri večstranskem koledarju so slike in podatki za tisk v datoteki ZIP.' }
 doc.css('p').each do |node|
  if node.text.include?('Za osebni predogled in prenos jih pošljemo strežniku')
   node.content='Vnosi se shranijo na tej napravi. Osebni predogled, PDF in slike pripravimo v brskalniku. Fotografija ostane le do zaprtja strani; strežniku je ne pošljemo.'
  end
 end
 if (grid=doc.at_css('.horoscope-grid'))
  grid.parent['data-horoscope-day']=Time.zone.today.iso8601
  grid.css('article').each do |article|
   paragraph=article.element_children.find { |node|node.name=='p' };next unless paragraph&&!paragraph.text.include?('Današnji horoskop še ni pripravljen.')
   current=Nokogiri::XML::Node.new('div',doc);current['data-horoscope-current']=Time.zone.today.iso8601
   paragraph.add_previous_sibling(current);current.add_child(paragraph)
   stamp=article.element_children.find { |node|node.name=='small' };current.add_child(stamp) if stamp
  end
 end
 if path=='/piskotki/'
   doc.css('tr').find { |node|node.text.include?('_koledar365_session') }&.remove
   doc.css('p').each { |node|node.inner_html=node.inner_html.gsub('kontaktnega obrazca','e-pošte').gsub('obdelava podatkov na strežniku','tehnični podatki ob obisku') }
 end
 if path=='/zasebnost/'
   main = doc.at_css('main')
   plan = main.at_css('.planning-notebook')&.unlink
   note = main.at_css('.editorial-note')&.unlink
   main.inner_html = ApplicationController.render(partial: 'pages/privacy_free')
   main.add_child(plan) if plan
   main.add_child(note) if note
 end
 if path.start_with?('/koledar/','/tedenski-koledar/')
  doc.css('.calendar-toolbar .tabs a').each { |node|node['href']='/'+node['href'] if node['href'].start_with?('?') }
 end
 # Keep the already public operator and empty-recipient share actions as real
 # mailto links. CDN-generated email redirects all point at one non-page URL.
 doc.css('a[href^="mailto:"]').each do |anchor|
  recipient = anchor['href'].delete_prefix('mailto:').split('?', 2).first
  next unless recipient.blank? || recipient == 'koledar365@gmail.com'
  anchor.add_previous_sibling(Nokogiri::XML::Comment.new(doc, 'email_off'))
  anchor.add_next_sibling(Nokogiri::XML::Comment.new(doc, '/email_off'))
 end
 doc.xpath('//text()[contains(., "koledar365@gmail.com") and not(ancestor::a or ancestor::script or ancestor::style)]').each do |text|
  text.add_previous_sibling(Nokogiri::XML::Comment.new(doc, 'email_off'))
  text.add_next_sibling(Nokogiri::XML::Comment.new(doc, '/email_off'))
 end
 # Version every referenced local SVG and add old-WebKit symbol fallbacks.
 SvgAssetReferences.rewrite_document!(doc, Rails.root.join('public'))
 script=Nokogiri::XML::Node.new('script',doc);script['type']='module';script['src']="/free/#{client_asset}";doc.at_css('head').add_child(script)
 doc.to_html
end
write=lambda do |path,html|
 file=out.join(path.delete_prefix('/'));file=file.join('index.html') if path.end_with?('/')
 FileUtils.mkdir_p(file.dirname);file.write(html)
end
removed_name_path=%r{\A/(?:koledar-z-imenom|imena|godovi)(?:/|\z)}
paths=Page.order(:path).reject { |page|page.path.match?(removed_name_path) || PublicPagePolicy.redirect(page.path) }.map { |page|[page.path,page.status=='published'] }+SunEngine::CITIES.keys.map { |city_id|["/soncni-vzhod-in-zahod/#{city_id}/",true] }+[['/fotografije-in-licence/',false],['/isci/',false]]
paths=paths.map { |path,indexable|path.match?(%r{\A/soncni-vzhod-in-zahod/[a-z0-9-]+/\z}) ? [path,true] : [path,indexable] }.uniq { |path,_|path }
unless partial || ENV['STATIC_LIMIT']
 # Remove only pages owned by the previous export. A deleted source must not
 # survive as indexable HTML in the next publication or its generated sitemap.
 previous=out.join('source-page-manifest.json')
 fallback=Rails.root.join('evidence/static-export.json')
 previous_paths=if previous.file?
   JSON.parse(previous.read).fetch('paths')
 elsif fallback.file?
   JSON.parse(fallback.read).fetch('paths',[])
 else
   []
 end
 (previous_paths-paths.map(&:first)).each do |old_path|
   next unless old_path.start_with?('/') && old_path.end_with?('/') && !old_path.include?('..') && !old_path.start_with?('/free/')
   directory=out.join(old_path.delete_prefix('/'))
   FileUtils.rm_f(directory.join('index.html'))
   Dir.rmdir(directory) if directory.directory? && directory.empty?
 end
 out.join('source-page-manifest.json').write(JSON.pretty_generate({paths:paths.map(&:first).sort})+"\n")
end
paths=paths.select { |path,_|partial.include?(path) } if partial
limit=ENV['STATIC_LIMIT']&.to_i;paths=paths.first(limit) if limit
paths.each_with_index do |(path,indexable),index|
 session.get(path);raise "#{path}: #{session.response.status}" unless session.response.status==200
 html=transform.call(session.response.body,path,indexable:indexable)
 if indexable && !partial && !limit
   old_file=out.join(path.delete_prefix('/'),'index.html')
   revisions[path]=PublicationRevisions.revision(html:html,previous_html:(old_file.read if old_file.file?),previous_record:previous_revisions[path],now:revision_time)
   html=PublicationRevisions.apply_html(html,revisions[path])
 end
 write.call(path,html);processed<<path
 puts "HTML #{index+1}/#{paths.size}" if index%200==0;STDOUT.flush
end
unless limit||partial
 (2026..2030).each do |year|
  (1..12).each do |month|
   %w[month week day list year].each do |view|
    session.get('/',params:{year:year,month:month,view:view,date:'%04d-%02d-01' % [year,month]})
    write.call('/free/views/home/%04d-%02d-%s.html' % [year,month,view],transform.call(session.response.body,'/',indexable:false))
   end
  end
 end
end
# Keep the weather markup, styles and script together in saved calendar views
# when a partial publication replaces the home page.
if partial&.include?('/')
 home=out.join('index.html').read
 shared_components=[
   /<section\b[^>]*\bid="city-card"[^>]*>.*?<\/section>/m,
   /<style\b[^>]*\bdata-page-styles="home"[^>]*>.*?<\/style>/m,
   /<script\b[^>]*\bsrc="\/assets\/city_card-[^"]+\.js"[^>]*><\/script>/m
 ].to_h do |pattern|
   [pattern, home[pattern] || raise('A shared home component is missing')]
 end
 Dir[out.join('free/views/home/*.html')].each do |file|
  source=File.read(file)
  next unless source.include?('id="city-card"')
  shared_components.each do |pattern, component|
   raise "Missing shared home component in #{file}" unless source.sub!(pattern) { component }
  end
  File.write(file,source)
 end
end
unless limit
 session.get('/te-strani-ni/');write.call('/404.html',transform.call(session.response.body,'/404.html',indexable:false))
end
out.join('free/assets.json').write(JSON.generate(assets))
search_titles = ExpansionCatalog.pages
search=Page.published.reject { |page|page.path.match?(removed_name_path) || PublicPagePolicy.redirect(page.path) }.map do |page|
 keywords=case page.path
 when %r{\A/prazniki/} then 'prazniki državni praznik dela prost dan dela prosti dnevi javni praznik'
 when %r{\A/solske-pocitnice/} then 'šolske počitnice šolski koledar zimske jesenske zimske prvomajske poletne počitnice osnovna šola srednja šola'
 when %r{\A/lunin-koledar/}, %r{\A/(?:lunine-mene|polna-luna|mlaj)/} then 'luna lunine mene mlaj polna luna ščip prvi krajec zadnji krajec lunacija'
 when %r{\A/delovni-dnevi/} then 'delovni dnevi delovne ure delovnik prazniki dela prost dan'
 when %r{\A/podaljsani-vikendi/}, %r{\A/nacrtovalnik-dopusta/} then 'podaljšani vikendi dopust prosti dnevi oddih prazniki'
 when %r{\A/soncni-vzhod-in-zahod/}, %r{\A/dolzina-dneva/} then 'sončni vzhod sončni zahod zlata ura dolžina dneva mesto'
 when '/premik-ure/' then 'premik ure prestavitev ure poletni čas zimski čas naprej nazaj menjava ure'
 when %r{\A/(?:solski-koledar|solski-urnik|studijski-koledar|matura|npz)/} then 'šolski študijski koledar urnik matura NPZ izpiti predmeti roki rezultati dosežki'
 when '/setveni-koledar/' then 'setveni koledar vrt vrtnarski setev sajenje sadike zelenjava moj vrt'
 when %r{\A/izplacila-} then 'izplačila nakazila pokojnine socialni transferji otroški dodatek CSD ZPIZ štipendije socialna pomoč'
 when '/soncni-mrk/' then 'sončni mrk sončev mrk delni popolni vidnost Slovenija opazovanje'
 when '/lunin-mrk/' then 'lunin mrk popolni delni polsenčni Luna vidnost Slovenija'
 when '/perzeidi/' then 'perzeidi meteorski roj utrinki avgust opazovanje Slovenija'
 when %r{\A/(?:koledar|mesecni-koledar|tedenski-koledar|prazen-koledar)/} then 'koledar datum dnevi mesec leto tedenski mesečni letni koledar'
 else ''
 end
 festival = page.family == 'festival_detail' ? OccasionCatalog.festival(page.path.split('/').last) : nil
 type = festival ? 'Festivali in prireditve' : (page.family == 'blog' ? 'Vodniki' : 'Koledar in orodja')
 keywords = OccasionCatalog.festival_search_text(festival) if festival
 keywords = SlovenianResources::SEARCH_TERMS.fetch(page.path, keywords)
 {title:search_titles.dig(page.path, :title) || page.display_title,path:page.path,type:type,folded:PersonName.fold([page.title,page.path,page.description,keywords].compact.join(' ')),priority:0}
end
search+=SunEngine::CITIES.map { |id,values|{title:"Sončni vzhod in zahod (#{values[0]})",path:"/soncni-vzhod-in-zahod/#{id}/",type:'Sončni časi',folded:PersonName.fold("#{values[0]} sončni vzhod sončni zahod zlata ura dolžina dneva mesto"),priority:1} }
# Retired name URLs stay out of public search, just as they stay out of the sitemap.
page_paths=Page.pluck(:path).to_set
event_path = ->(event) { OccasionCatalog.event_path(event, page_paths) }
events=CalendarEvent.ordered.to_a
search+=events.reject { |event| event.category == 'festival' }.map do |event|
 path=event_path.call(event)
 kind='Prazniki in dnevi'
 tags=[event.title,event.on.iso8601,"#{event.on.day}. #{CalendarEngine::MONTHS.fetch(event.on.month-1)} #{event.on.year}",CalendarEngine::DAYS.fetch(event.on.cwday-1),event.metadata['place'],kind]
 tags<<'dela prost dan dela prost dan' if event.work_free
 tags<<'državni praznik' if event.state_holiday
 {title:event.title.sub(/\A./) { |letter|letter.upcase },path:path,type:kind,folded:PersonName.fold(tags.compact.join(' ')),priority:event.work_free ? -2 : 2}
end
out.join('free/search.json').write(JSON.generate(search))
out.join('free/events.json').write(events.map { |event| event.attributes.merge('path'=>event_path.call(event)) }.to_json)
unless partial && !partial.include?(OccasionCatalog::PATH)
  files=events.select { |event| event.category=='festival' }.to_h do |event|
    [OccasionCatalog.ics_path(event.slug,event.on), OccasionCatalog.ics(event)]
  end
  Dir[out.join('festivali/**/*.ics')].each do |file|
    FileUtils.rm_f(file) unless files.key?("/#{Pathname.new(file).relative_path_from(out)}")
  end
  files.each { |path, body| write.call(path,body) }
end
%w[sitemap.xml sitemap-pages.xml robots.txt].each do |path|
 session.get('/'+path)
 body=session.response.body
 body=PublicationRevisions.apply_sitemap(body,revisions) if path=='sitemap-pages.xml' && !partial && !limit
 write.call('/'+path,body)
end
revision_path.write(JSON.pretty_generate(revisions)+"\n") unless partial || limit
(2027..2030).each { |year|session.get("/prazniki/#{year}.ics");write.call("/prazniki/#{year}.ics",session.response.body) }
css=Dir[out.join('assets/holidays-*.css')].first;FileUtils.cp(css,out.join('free/holidays.css')) if css
cities=CityCatalog.all.map { |city|city.slice('id','name','coordinates') }
Rails.root.join('functions/cities.js').write('export default '+cities.to_json+';')
# No server sessions, authentication material, contacts or private exports enter this directory.
headers=<<~HEADERS
/*
  X-Content-Type-Options: nosniff
  Referrer-Policy: strict-origin-when-cross-origin
  Permissions-Policy: camera=(), microphone=(), geolocation=(self)
  Content-Security-Policy: default-src 'self'; script-src 'self' 'wasm-unsafe-eval' https://www.googletagmanager.com; worker-src 'self' blob:; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob: https://www.googletagmanager.com https://*.google-analytics.com; font-src 'self' blob:; connect-src 'self' blob: https://www.googletagmanager.com https://*.google-analytics.com; frame-src https://docs.google.com/forms/; object-src 'none'; base-uri 'self'; form-action 'self' mailto:; frame-ancestors 'none'
  Cache-Control: public, max-age=0, must-revalidate
/*.ics
  Content-Type: text/calendar; charset=utf-8
  Content-Disposition: attachment
/visuals/*
  ! Cache-Control
  Cache-Control: public, max-age=31536000, immutable
/horoscope/art/*
  ! Cache-Control
  Cache-Control: public, max-age=31536000, immutable
/school/*.svg
  ! Cache-Control
  Cache-Control: public, max-age=31536000, immutable
/school/logos/*.svg
  ! Cache-Control
  Cache-Control: public, max-age=31536000, immutable
/assets/*
  ! Cache-Control
  Cache-Control: public, max-age=31536000, immutable
/images/responsive/*
  ! Cache-Control
  Cache-Control: public, max-age=31536000, immutable
/free/#{client_asset}
  ! Cache-Control
  Cache-Control: public, max-age=31536000, immutable
/free/engine/*
  ! Cache-Control
  Cache-Control: public, max-age=31536000, immutable
/prenosi/*
  ! Cache-Control
  Cache-Control: public, max-age=31536000, immutable
/koledarji/2027-2030/*
  ! Cache-Control
  Cache-Control: public, max-age=31536000, immutable
/prenosi/lunin-koledar/*
  ! Cache-Control
  Cache-Control: public, max-age=3600
/prenosi/*.pdf
  X-Robots-Tag: noindex
/prenosi/*.zip
  X-Robots-Tag: noindex
/prenosi/*.xlsx
  X-Robots-Tag: noindex
/free/views/*
  X-Robots-Tag: noindex
/404.html
  X-Robots-Tag: noindex
/llms.txt
  ! Cache-Control
  Content-Type: text/plain; charset=utf-8
  Cache-Control: public, max-age=0, must-revalidate
/upravljanje/*
  X-Robots-Tag: noindex
HEADERS
out.join('_headers').write(headers)
# Cloudflare redirects run before assets, including stale bookmarks to aliases.
redirect_file=out.join('_redirects')
redirect_lines=redirect_file.exist? ? redirect_file.readlines.map(&:strip) : []
redirect_sources=PublicPagePolicy::REDIRECTS.keys.flat_map { |path| [path,path.delete_suffix('/')] }
icon_paths=%w[/favicon.ico /apple-touch-icon.png /apple-touch-icon-precomposed.png]
redirect_lines.reject! { |line| redirect_sources.include?(line.split.first) || icon_paths.include?(line.split.first) }
PublicPagePolicy::REDIRECTS.each do |source,destination|
 [source,source.delete_suffix('/')].each { |path| redirect_lines << "#{path} #{destination} 301" }
end
# Browsers and home-screen shortcuts may request these before parsing the HTML.
icon_paths.each { |source| redirect_lines << "#{source} /icon.png 200" }
redirect_file.write(redirect_lines.join("\n")+"\n")
AdvertisingRoutes.generate(root: Rails.root, output: out, enabled: AdvertisingConfig.enabled?, existing_routes: ['/vreme/*','/horoskop/*','/city-detect*','/koledar-z-imenom','/koledar-z-imenom/*','/imena','/imena/*','/godovi','/godovi/*','/free/names','/free/names/*','/free/search.json','/sitemap-names.xml','/sitemap.xml','/sitemap-pages.xml','/robots.txt'])
# Re-materialize after all page and asset transforms so the final static tree
# always contains every content-addressed SVG referenced by generated CSS/HTML.
SvgAssetReferences.materialize_fingerprinted_assets!(Rails.root.join('public'),out)
report={built_at:Time.current.iso8601,html_count:processed.size,paths:processed,output:out.relative_path_from(Rails.root).to_s}
Rails.root.join(partial ? 'evidence/static-export-partial.json':'evidence/static-export.json').write(JSON.pretty_generate(report));puts report.except(:paths).to_json
