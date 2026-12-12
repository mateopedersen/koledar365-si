require 'test_helper'

class GuideWorksheetsTest < ActionDispatch::IntegrationTest
  test 'each local photograph has a matching credit, checksum and license on the rights page' do
    get '/fotografije-in-licence/'
    assert_response :success
    EditorialCatalog.articles.each do |slug, article|
      photo = article.fetch('photo')
      local = Rails.root.join('public', EditorialCatalog.image(slug).delete_prefix('/'))
      assert_equal photo.fetch('webp_sha256'), Digest::SHA256.file(local).hexdigest, slug
      assert_select "li[id='blog-#{slug}']" do
        assert_select 'a[href=?]', photo.fetch('license_url')
        assert_select 'a[href=?]', photo.fetch('source')
      end
    end
  end

  test 'each guide offers its own example in HTML and as a spreadsheet' do
    files = EditorialCatalog.articles.map do |slug, article|
      section = article.fetch('sections').find { |item| item['worksheet'] }
      worksheet = section.fetch('worksheet')
      path = EditorialCatalog.worksheet_path(slug)
      get EditorialCatalog.path(slug)
      assert_response :success
      assert_select '.editorial-lead', text: article.fetch('lead')
      assert_select '#delovni-list h2', count: 1, text: section.fetch('heading')
      assert_select 'article h1', count: 1
      assert_select 'section#delovni-list h2#worksheet-title', text: section.fetch('heading')
      assert_select 'section#delovni-list h3#worksheet-example', text: worksheet.fetch('title')
      assert_select '.worksheet-rows dt', count: worksheet['rows'].size
      assert_select "a[download][href='#{path}']", count: 1
      get path
      assert_response :success
      assert_equal 'text/csv', response.media_type
      rows = CSV.parse(response.body.dup.force_encoding('UTF-8').delete_prefix("\uFEFF"), col_sep: ';')
      assert_equal worksheet['columns'], rows.shift
      assert_equal worksheet['rows'].map { |row| [*row, ''] }, rows
      assert rows.flatten.none? { |value| value.match?(/\A[\s]*[=+@-]/) }
      rows
    end
    assert_equal 22, files.length
    assert_equal files.length, files.uniq.length
    get '/delovni-listi/ni-vodnika.csv'
    assert_response :not_found
  end
end
