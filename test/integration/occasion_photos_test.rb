require 'test_helper'

class OccasionPhotosTest < ActionDispatch::IntegrationTest
  test 'unconfirmed school years keep noindex and show different licensed locations without making up dates' do
    photos = JSON.parse(Rails.root.join('public/school/data.json').read).fetch('photos')
    %w[autumn winterEast spring summer].each_with_index do |season, offset|
      year = 2027 + offset
      get "/solske-pocitnice/#{year}-#{year + 1}/"
      assert_response :success
      assert_select 'meta[name=robots][content*="noindex"]'
      assert_select '.school-page[data-held="true"]' do
        assert_select 'h1', count: 1
        assert_select '.sp-hero-art img[src=?][alt=?]', photos[season]['display_path'], photos[season]['alt']
        assert_select 'a[href=?]', "/fotografije-in-licence/#pocitnice-foto-#{season}"
        assert_select '[data-break-id]', count: 0
      end
    end
  end

  test 'school holidays share all seven local photographs with the license register' do
    photos = JSON.parse(Rails.root.join('public/school/data.json').read).fetch('photos')
    get '/solske-pocitnice/'
    assert_response :success
    assert_select 'a[href="/fotografije-in-licence/#fotografije-solskih-pocitnic"]'
    get '/fotografije-in-licence/'
    assert_response :success
    assert_select '#fotografije-solskih-pocitnic', count: 1
    assert_select '.photo-license-nav a[href="#fotografije-solskih-pocitnic"]', count: 1
    assert_select '.school-photo-licenses article', count: photos.size
    photos.each do |key, photo|
      assert_select "#pocitnice-foto-#{key}", count: 1 do
        assert_select 'img[src=?][alt=?]', photo.fetch('display_path'), photo.fetch('alt')
        assert_select 'dd', text: photo.fetch('author')
        assert_select 'dd', text: ImageRights.license_label(photo.fetch('license'))
        assert_select 'a[href=?]', photo.fetch('source')
        assert_select 'a[href=?]', photo['licenseUrl'] if photo['licenseUrl'].present?
      end
    end
  end

  test 'dated examples use a local photo with a license, a working guide and responsive variants' do
    photos = HolidayPhotoCatalog.all
    assert_equal photos.size, photos.map { |photo| photo.fetch('slug') }.uniq.size
    photos.each do |photo|
      assert photo.fetch('reviewed')
      %w[author source license alt_sl caption_sl].each { |key| assert photo.fetch(key).present?, photo['slug'] }
      %w[small_path local_path].each do |key|
        file = Rails.root.join('public', photo.fetch(key).delete_prefix('/'))
        hash_key = key == 'small_path' ? 'small_sha256' : 'sha256'
        assert_equal photo.fetch(hash_key), Digest::SHA256.file(file).hexdigest, photo['slug']
      end
    end

    features = JSON.parse(Rails.root.join('data/occasion_features_sl.json').read)
    features.each do |path, feature|
      photo = HolidayPhotoCatalog.find(feature.fetch('photo'))
      assert photo, path
      get feature.fetch('href')
      assert_response :success, feature.fetch('href')
      assert_select 'link[rel=canonical][href=?]', "https://koledar365.si#{feature.fetch('href')}"
      get path
      assert_response :success
      assert_select 'figure.occasion-feature', count: 1 do
        assert_select 'img[src=?][alt=?]', photo.fetch('local_path'), photo.fetch('alt_sl')
        assert_select 'figcaption a[href=?]', feature.fetch('href')
        assert_select 'figcaption a[href=?]', "/fotografije-in-licence/#praznik-#{photo.fetch('slug')}"
      end
    end
  end

  test 'flag day and Candlemas have their own lead image, independent of related cards' do
    %w[dan-slovenske-zastave svecnica].each do |slug|
      get "/pomembni-dnevi/#{slug}/"
      assert_response :success
      assert_select '.observance-hero .observance-photo img[src=?][srcset]', "/images/observances/#{slug}.webp"
      assert_select '.observance-hero figcaption a[href=?]', "/fotografije-in-licence/#praznik-#{slug}"
    end
  end
end
