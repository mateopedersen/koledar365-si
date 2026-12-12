require 'csv'

class EditorialCatalog
  HUB = '/blog/'
  TITLE = 'Vodniki za koledar in načrtovanje'
  DESCRIPTION = 'Vodniki s preglednicami za vaš načrt. Primerjajte dopust, razporedite delovne ure ali preverite datume pred tiskanjem.'
  AUTHOR_PATH = '/o-nas/#o-urednistvu'

  def self.read(name)
    JSON.parse(Rails.root.join("data/blog/#{name}.json").read)
  end

  def self.articles = (@articles ||= read('articles').freeze)
  def self.sources = (@sources ||= read('sources').freeze)
  def self.notes = (@notes ||= read('topic_notes').freeze)
  def self.path(slug) = "#{HUB}#{slug}/"
  def self.article(pathname)
    return unless pathname.start_with?(HUB)

    articles[pathname.delete_prefix(HUB).delete_suffix('/')]
  end

  def self.image(slug) = "/images/blog/#{slug}.webp"

  def self.worksheet_path(slug)
    articles.fetch(slug)
    "/delovni-listi/#{slug}.csv"
  end

  def self.worksheet_csv(slug)
    sheet = articles.fetch(slug).fetch('sections').find { |section| section.key?('worksheet') }.fetch('worksheet')
    headings = sheet.fetch('columns')
    body = CSV.generate(col_sep: ';', row_sep: "\r\n", force_quotes: true) do |csv|
      csv << headings
      sheet.fetch('rows').each do |row|
        raise ArgumentError, "Invalid worksheet width for #{slug}" unless row.size == headings.size - 1
        csv << [*row, '']
      end
    end
    "\uFEFF" + body
  end

  def self.apply!
    rows = { HUB => { 'title' => TITLE, 'description' => DESCRIPTION } }
    articles.each { |slug, record| rows[path(slug)] = record }
    Page.transaction do
      Page.where(family: 'blog').where.not(path: rows.keys).delete_all
      rows.each do |pathname, record|
        page = Page.find_or_initialize_by(path: pathname)
        page.assign_attributes(title: record.fetch('title'), description: record.fetch('description'), family: 'blog', status: 'published')
        page.save! if page.changed?
      end
    end
  end
end
