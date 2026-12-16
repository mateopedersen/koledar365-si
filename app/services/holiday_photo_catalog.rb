class HolidayPhotoCatalog
  def self.all
    @all ||= JSON.parse(Rails.root.join('data/holiday_photos_sl.json').read).fetch('photos').freeze
  end

  def self.find(slug)
    @reviewed ||= all.select { |photo| photo['reviewed'] == true }.index_by { |photo| photo.fetch('slug') }.freeze
    @reviewed[slug]
  end

  def self.feature(path)
    @features ||= JSON.parse(Rails.root.join('data/occasion_features_sl.json').read).freeze
    @features[path]
  end
end
