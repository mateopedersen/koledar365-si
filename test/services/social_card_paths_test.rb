require 'minitest/autorun'
require 'tmpdir'
require 'pathname'
require_relative '../../lib/social_card_paths'

class SocialCardPathsTest < Minitest::Test
  def setup
    @dir = Pathname(Dir.mktmpdir)
    @old = 'druzabno/pages/1/11111111111111111111.png'
    @new = 'druzabno/pages/1/22222222222222222222.png'
    @dir.join(@old).dirname.mkpath
    @dir.join(@new).binwrite('current')
    @html = @dir.join('index.html')
    @copy = @dir.join('view.html')
    @original = %(<meta property="og:image" content="https://koledar365.si/#{@new}">) * 2
    [@html, @copy].each { |file| file.binwrite(@original) }
    @documents = { @new => Set[@html, @copy] }
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  def test_repeated_build_keeps_the_existing_card_on_all_views
    @dir.join(@old).binwrite('current')
    assert_equal Set[@old], SocialCardPaths.reuse_identical(@dir, @documents)
    [@html, @copy].each { |file| assert_equal @original.gsub(@new, @old), file.binread }
  end

  def test_changed_card_and_different_page_are_not_reused
    @dir.join(@old).binwrite('previous')
    other = @dir.join(@old.sub('pages/1/', 'pages/2/'))
    other.dirname.mkpath
    other.binwrite('current')
    assert_equal Set[@new], SocialCardPaths.reuse_identical(@dir, @documents)
    assert_equal @original, @html.binread
  end

  def test_existing_independent_references_are_not_merged
    @dir.join(@old).binwrite('current')
    @documents[@old] = Set[@copy]
    assert_equal Set[@old, @new], SocialCardPaths.reuse_identical(@dir, @documents)
    assert_equal @original, @html.binread
  end
end
