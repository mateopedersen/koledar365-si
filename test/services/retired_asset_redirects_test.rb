# frozen_string_literal: true

require 'minitest/autorun'
require 'tmpdir'
require 'fileutils'
require_relative '../../lib/retired_asset_redirects'

class RetiredAssetRedirectsTest < Minitest::Test
  def setup
    @site = Pathname.new(Dir.mktmpdir)
    @clients = @site.join('free')
    @clients.mkpath
    @clients.join('client.js').write('current')
    @active = @clients.join('client-3c09be366d9d5e42.js')
    @active.write('current')
    @site.join('images').mkpath
    @history = RetiredAssetRedirects::HISTORY
    @history.fetch('cards').each_value do |entry|
      slug = entry.fetch('page')
      @site.join(slug).mkpath
      @site.join(slug, 'index.html').write(%(<meta property="og:image" content="https://koledar365.si/images/#{slug}.webp">))
      @site.join('images', "#{slug}.webp").write(slug)
    end
    @file = @site.join('_redirects')
    @file.write("/first /second 301\n/druzabno/pages/347/48b1f0065a7b9f287caa.png /druzabno/pages/347/006d935124fbd92a7bb1.png 301\n")
  end

  def teardown
    FileUtils.remove_entry(@site)
  end

  def test_retired_cards_go_directly_to_their_pages_current_image
    RetiredAssetRedirects.write(@site)
    rules = @file.readlines(chomp: true)
    assert_equal '/first /second 301', rules.first
    assert_equal 88, rules.count { |line| line.start_with?('/druzabno/pages/') }
    assert_includes rules, '/druzabno/pages/347/48b1f0065a7b9f287caa.png /images/solski-koledar.webp 301'
    assert_includes rules, '/druzabno/pages/347/006d935124fbd92a7bb1.png /images/solski-koledar.webp 301'
    assert_includes rules, '/druzabno/pages/298/ab4e5adf0ca4892bb360.png /images/odstevanje.webp 301'
    assert_includes rules, '/druzabno/pages/301/c684a719fb25b64fc166.png /images/prestopno-leto.webp 301'
    refute rules.any? { |line| line.include?('*') || line.include?(' /druzabno/pages/') }
    RetiredAssetRedirects.write(@site)
    assert_equal rules, @file.readlines(chomp: true)
  end

  def test_an_older_alias_on_the_same_page_is_flattened
    old = '/druzabno/pages/347/7bdb680a37708199842f.png'
    @file.open('a') { |f| f.puts "#{old} /druzabno/pages/347/006d935124fbd92a7bb1.png 301" }
    RetiredAssetRedirects.write(@site)
    assert_includes @file.read, "#{old} /images/solski-koledar.webp 301\n"
    refute_includes @file.read, ' /druzabno/pages/347/'
  end

  def test_clients_are_retired_only_after_they_disappear_and_can_be_restored
    last = @clients.join('client-ffeeddccbbaa0000.js')
    last.write('retired')
    previous = RetiredAssetRedirects.clients_in(@site)
    last.delete
    RetiredAssetRedirects.write(@site, previous_clients: previous)
    %w[ffeeddccbbaa0000 c2617b41c1ad649f 9f43e075ccd5d5b3].each do |key|
      assert_includes @file.read, "/free/client-#{key}.js /free/client.js 302\n"
    end
    refute_includes @file.read, @active.basename.to_s
    assert_equal 'current', @active.read
    last.write('restored')
    RetiredAssetRedirects.write(@site)
    refute_includes @file.read, last.basename.to_s
  end

  def test_no_external_missing_or_chained_destination_can_be_published
    before = @file.read
    home = @site.join('odstevanje', 'index.html')
    [nil, 'https://example.org/images/test.webp', 'https://koledar365.si/images/missing.png'].each do |value|
      home.write(%(<meta property="og:image" content="#{value}">))
      assert_raises(RuntimeError) { RetiredAssetRedirects.write(@site) }
      assert_equal before, @file.read
    end
    home.write('<meta property="og:image" content="https://koledar365.si/images/odstevanje.webp">')
    @file.write("/free/client.js /other.js 302\n")
    assert_raises(RuntimeError) { RetiredAssetRedirects.write(@site) }
  end

  def test_page_rule_limit_enforced_before_writing
    @file.write((1..2000).map { |n| "/old-#{n} /same 301\n" }.join)
    assert_raises(RuntimeError) { RetiredAssetRedirects.write(@site) }
    assert_equal 2000, @file.readlines.length
  end
end
