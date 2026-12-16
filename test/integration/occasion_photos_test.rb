require 'test_helper'

class OccasionPhotosTest < ActionDispatch::IntegrationTest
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
