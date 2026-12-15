require_relative '../config/environment'
require 'nokogiri'
require 'pathname'
require 'set'
require 'uri'
require_relative '../lib/social_card_paths'

site=Rails.root.join('site')
documents=Hash.new { |hash,card| hash[card]=Set.new }
Dir[site.join('**/*.html')].each do |file|
 document=Nokogiri::HTML(File.read(file))
 document.css('meta[property="og:image"],meta[name="twitter:image"]').each do |node|
  value=node['content'].to_s
  next if value.empty?
  uri=URI.parse(value)
  next unless uri.host=='koledar365.si'
  next unless uri.path.start_with?('/druzabno/pages/') && uri.path.end_with?('.png')
  documents[uri.path.delete_prefix('/')] << file
 end
end

Page.find_each do |page|
 path=site.join('druzabno/pages',page.id.to_s,SocialImage.key(page)+'.png')
 relative=path.relative_path_from(site).to_s
 next unless documents.key?(relative)
 FileUtils.mkdir_p(path.dirname)
 SocialImage.render(page,path) unless path.file?
end

missing=documents.keys.reject { |relative|site.join(relative).file? }
raise "Missing referenced social-card images: #{missing.first(10).join(', ')}" unless missing.empty?

referenced=SocialCardPaths.reuse_identical(site,documents)
files=Dir[site.join('druzabno/pages/**/*.png')]
stale=files.reject { |file|referenced.include?(Pathname.new(file).relative_path_from(site).to_s) }
stale.each { |file|File.delete(file) }
Dir[site.join('druzabno/pages/**/')].sort_by { |directory|-directory.length }.each do |directory|
 Dir.rmdir(directory) if File.directory?(directory) && Dir.empty?(directory)
end
puts({referenced_social_cards:referenced.size,removed_stale_cards:stale.size}.to_json)
