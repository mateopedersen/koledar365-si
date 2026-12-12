require 'test_helper'

class ImageRightsTest < ActiveSupport::TestCase
  test 'the astronomy calendar credits NASA separately from the mission label' do
    photo = SlovenianSkyCalendar::COVER
    image = {'@type' => 'ImageObject', 'contentUrl' => 'https://koledar365.si' + photo.fetch('path'), 'creditText' => photo.fetch('credit')}
    ImageRights.apply!(image, origin: 'https://koledar365.si')
    assert_equal({'@type' => 'Organization', 'name' => 'NASA'}, image['creator'])
    assert_equal photo.fetch('credit'), image['creditText']
    assert_equal photo.fetch('source'), image['acquireLicensePage']
    assert_equal photo.fetch('license_url'), image['license']
    assert_includes image['copyrightNotice'], 'Artemis II'
  end

  test 'photograph references use web addresses and render credit as text' do
    helpers = ApplicationController.helpers
    label = 'Foto <Studio> & partner'
    html = helpers.image_reference_link(label, 'https://example.org/photo?width=800&height=600')
    link = Nokogiri::HTML.fragment(html).at_css('a')
    assert_equal label, link.text
    assert_equal 'https://example.org/photo?width=800&height=600', link['href']
    assert_nil link.at_css('studio')

    ['mailto:studio@example.org', '/photos/original', 'https://user@example.org/photo'].each do |url|
      fragment = Nokogiri::HTML.fragment(helpers.image_reference_link(label, url))
      assert_equal label, fragment.text
      assert_empty fragment.element_children
    end
  end

  test 'reviewed photographic attribution does not invent copyright ownership' do
    photo = HolidayPhotoCatalog.all.find { |item| item['author'].present? && item['license_url'].present? }
    object = {'@type' => 'ImageObject', 'contentUrl' => 'https://koledar365.si' + photo.fetch('local_path')}
    ImageRights.apply!([object], origin: 'https://koledar365.si')
    assert_equal photo['author'], object.dig('creator','name')
    assert_equal photo['license_url'], object['license']
    assert_equal photo['source'], object['acquireLicensePage']
    assert_includes object['copyrightNotice'], photo['license']
    assert_includes object['copyrightNotice'], photo['author']
    refute_includes object['copyrightNotice'], '©'
  end

  test 'owned calendar rights and AI illustration credit remain distinct' do
    own = {'@type' => 'ImageObject', 'contentUrl' => 'https://koledar365.si/koledarji/2027-2030/original/example.webp'}
    ai = {'@type' => 'ImageObject', 'contentUrl' => 'https://koledar365.si/garden/hero.webp', 'creditText' => 'Koledar365; ilustracija, ustvarjena z umetno inteligenco.'}
    foreign = {'@type' => 'ImageObject', 'contentUrl' => 'https://example.com/photo.jpg'}
    ImageRights.apply!({'@graph' => [own,ai,foreign]}, origin: 'https://koledar365.si')
    assert_equal 'Koledar365', own['copyrightNotice']
    assert_equal 'Organization', own.dig('creator','@type')
    assert_equal 'https://koledar365.si/pogoji-uporabe/#gradiva', own['license']
    assert_includes ai['copyrightNotice'], 'umetno inteligenco'
    refute_includes ai['copyrightNotice'], '©'
    assert_includes ai['creditText'], 'umetno inteligenco'
    assert_nil foreign['creator']
  end

  test 'public domain and CC0 notices preserve the reviewed rights status' do
    assert_includes ImageRights.rights_notice({'license' => 'Public domain'}), 'Javna domena'
    assert_includes ImageRights.rights_notice({'license' => 'CC0'}), 'brez pridržanih'
    assert_nil ImageRights.rights_notice({'author' => 'Unknown'})
    assert_equal 'Reviewed notice', ImageRights.rights_notice({'copyright_notice' => 'Reviewed notice', 'license' => 'CC0'})
  end

  test 'small photographs inherit the original reviewed source and license' do
    photo = HolidayPhotoCatalog.all.find { |item| item['small_path'].present? }
    object = {'@type' => 'ImageObject', 'contentUrl' => 'https://koledar365.si' + photo.fetch('small_path')}
    ImageRights.apply!(object, origin: 'https://koledar365.si')
    assert_equal photo['source'], object['acquireLicensePage']
    assert_equal ImageRights.rights_notice(photo), object['copyrightNotice']
  end

  test 'all catalog photographs publish a reviewed rights notice and license' do
    ImageRights.photos.each do |path, photo|
      object = {'@type' => 'ImageObject', 'contentUrl' => 'https://koledar365.si' + path}
      ImageRights.apply!(object, origin: 'https://koledar365.si')
      assert object['copyrightNotice'].present?, path
      assert object['license'].present?, path
      assert_equal photo['source'], object['acquireLicensePage'], path
    end
  end

  test 'editorial photographs carry attribution from their reviewed source' do
    EditorialCatalog.articles.each do |slug, article|
      photo = article.fetch('photo')
      object = {
        '@type' => 'ImageObject',
        'contentUrl' => 'https://koledar365.si' + EditorialCatalog.image(slug),
        'creditText' => photo.fetch('credit'),
        'license' => photo.fetch('license_url')
      }

      ImageRights.apply!(object, origin: 'https://koledar365.si')

      assert_equal photo['credit'], object.dig('creator', 'name'), slug
      assert_equal photo['source'], object['acquireLicensePage'], slug
      assert_equal photo['license_url'], object['license'], slug
      assert_includes object['copyrightNotice'], photo['license'], slug
    end
  end
end
