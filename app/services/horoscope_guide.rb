class HoroscopeGuide
  PROFILES = JSON.parse(Rails.root.join('data/horoscope/signs.json').read).map(&:freeze).freeze
  SIGN_EDITORIAL = JSON.parse(Rails.root.join('data/horoscope/sign_editorial.json').read).freeze

  def self.editorial_for_path(path)
    slug = path[%r{\A/horoskop/([a-z]+)/\z}, 1]
    SIGN_EDITORIAL[slug]
  end

  attr_reader :today, :slug
  def initialize(today, slug)
    @today, @slug = today, slug
  end
  def profile = PROFILES.find { |row| row['slug'] == slug }
  def sign_editorial = SIGN_EDITORIAL.fetch(slug)
  def calculator? = slug == 'izracun-znamenja'
  def profiles = PROFILES
  def edition
    @edition ||= begin
      row = JSON.parse(Rails.root.join('public/horoscope/daily.json').read)
      date = Date.iso8601(row.fetch('local_date'))
      raise 'Invalid dated edition' if date > today || row.fetch('signs').keys.sort != Zodiac::SIGNS.keys.sort
      row
    rescue Errno::ENOENT, JSON::ParserError, KeyError, Date::Error, RuntimeError
      { 'signs' => {}, 'sky' => {} }
    end
  end
  def current? = edition['local_date'] == today.iso8601
  def edition_date = edition['local_date'] && Date.iso8601(edition['local_date'])
  def reading(key = slug) = edition.fetch('signs')[key] || {}
  def seasons
    @seasons ||= JSON.parse(Rails.root.join('public/horoscope/seasons-v1.json').read).fetch('years')
  rescue Errno::ENOENT, JSON::ParserError, KeyError
    {}
  end
  def season = profile && seasons.dig(today.year.to_s, slug)
  def transitions
    return [] unless profile
    CalendarEngine::YEARS.filter_map do |year|
      period = seasons.dig(year.to_s, slug)
      next unless period
      period.values_at('starts_at', 'ends_at').map { |stamp| Time.iso8601(stamp).in_time_zone('Europe/Ljubljana') }
    end
  end
  def profile_data = PROFILES.map { |row| row.slice('slug', 'name', 'rising') }
end
