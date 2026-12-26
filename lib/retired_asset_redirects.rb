# frozen_string_literal: true

require 'json'
require 'nokogiri'
require 'pathname'
require 'uri'

# Only known published URLs are aliases. Unknown revisions must still return 404.
module RetiredAssetRedirects
  module_function

  CLIENT = %r{\A/free/client-([a-f0-9]{16})\.js\z}
  HISTORY = JSON.parse(File.read(File.expand_path('../config/retired_assets.json', __dir__))).freeze

  def clients_in(site)
    site.glob('free/client-*.js').filter_map do |file|
      CLIENT.match("/#{file.relative_path_from(site)}")&.[](1)
    end
  end

  def cover(site, page)
    raise 'Invalid page name' unless page.match?(/\A[a-z0-9-]+\z/)

    document = Nokogiri::HTML(site.join(page, 'index.html').read)
    image = URI.parse(document.at_css('meta[property="og:image"]')&.[]('content').to_s)
    unless image.is_a?(URI::HTTPS) && image.host == 'koledar365.si' && image.port == 443 &&
           !image.userinfo && !image.query && !image.fragment &&
           image.path.match?(%r{\A/(?:images|druzabno)/(?:[a-zA-Z0-9_-]+/)*[a-zA-Z0-9_-]+\.(?:png|webp|jpe?g|avif)\z}) &&
           site.join(image.path.delete_prefix('/')).file?
      raise "Missing or invalid local share image for #{page}"
    end
    image.path
  end

  def write(site, previous_clients: [], history: HISTORY)
    file = site.join('_redirects')
    lines = file.readlines(chomp: true)
    aliases = {}
    clients = history.fetch('clients') + previous_clients
    lines.each do |line|
      source, target, = line.split
      key = CLIENT.match(source)&.[](1)
      clients << key if key && target == '/free/client.js'
    end
    raise 'No stable browser adapter' unless site.join('free/client.js').file?

    clients.uniq.each do |key|
      raise 'Invalid client fingerprint' unless key.match?(/\A[a-f0-9]{16}\z/)
      aliases["/free/client-#{key}.js"] = ['/free/client.js', 302]
    end
    # Each group contains the published revisions of one card and its
    # pre-existing aliases. Follow that page's current photo, even if it changes.
    history.fetch('cards').each do |id, group|
      raise 'Invalid page id' unless id.match?(/\A\d+\z/)
      target = cover(site, group.fetch('page'))
      group.fetch('keys').each do |key|
        raise 'Invalid card key' unless key.match?(/\A[a-f0-9]{20}\z/)
        aliases["/druzabno/pages/#{id}/#{key}.png"] = [target, 301]
      end
    end

    lines.reject! { |line| aliases.key?(line.split.first) }
    existing = lines.to_h { |line| [line.split.first, true] }
    aliases.sort.each do |source, (target, status)|
      # A rollback can make a previously retired fingerprint current again.
      next if site.join(source.delete_prefix('/')).file?
      raise "Chained asset redirect: #{target}" if existing[target]

      lines << "#{source} #{target} #{status}"
    end
    raise 'Cloudflare Pages redirect limit exceeded' if lines.count { |line| line.start_with?('/') } > 2000
    file.write(lines.join("\n") + "\n")
  end
end
