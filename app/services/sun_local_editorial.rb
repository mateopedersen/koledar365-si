require 'uri'

class SunLocalEditorial
  BASE_PATH = '/soncni-vzhod-in-zahod/'
  USNO_ONE_DAY = 'https://aa.usno.navy.mil/api/rstt/oneday'
  MAPS = 'https://www.e-prostor.gov.si/dostopi/javni-dostop/'

  def self.for(city_id)
    guide = guides[city_id]
    return unless guide

    date = Date.iso8601(guide.fetch('date'))
    here = SunEngine.calculate(date, city_id)
    peer_id = guide.fetch('peer')
    peer = SunEngine.calculate(date, peer_id)
    day = LunarCalendar.date_label(date.iso8601)
    rise, sunset, dawn, dusk = here.values_at(:rise, :set, :civil_dawn, :civil_dusk).map { |time| clock(time) }
    # The two ends of the common interval are rounded inwards. In the
    # individual displays, keep the same clock minute as the interactive sky.
    common_start = [here, peer].map { |point| point.fetch(:rise) }.max
    common_end = [here, peer].map { |point| point.fetch(:set) }.min
    first = common_start.change(sec: 0)
    first += 1.minute if common_start > first
    last = common_end.change(sec: 0)
    here_link = "[#{here.fetch(:name)}](#{BASE_PATH}#{city_id}/?date=#{date.iso8601}#izracun)"
    peer_link = "[#{peer.fetch(:name)}](#{BASE_PATH}#{peer_id}/?date=#{date.iso8601}#izracun)"
    offset = here.fetch(:rise).utc_offset / 3600
    coordinates = [here.fetch(:latitude), here.fetch(:longitude)].join(',')
    primary_url = "#{USNO_ONE_DAY}?#{URI.encode_www_form(date: date.iso8601, coords: coordinates, tz: offset)}"

    {
      'title' => guide.fetch('title'),
      'subheading' => "#{here.fetch(:name)} in #{peer.fetch(:name)} ob istem času",
      'paragraphs' => [
        guide.fetch('body'),
        "Izračun za #{day} (#{here_link}) pokaže civilni svit ob #{dawn}, sončni vzhod ob #{rise}, zahod ob #{sunset} in konec civilnega mraka ob #{dusk}. Na drugi lokaciji (#{peer_link}) Sonce vzide ob #{clock(peer.fetch(:rise))} in zaide ob #{clock(peer.fetch(:set))}.",
        "Za skupni termin upoštevajte poznejši vzhod in zgodnejši zahod. Med #{clock(first)} in #{clock(last)} je Sonce po izračunu nad obzorjem v obeh krajih. Izberite ime kraja za prikaz istega dne na časovni osi."
      ],
      'links' => ["#{BASE_PATH}#{peer_id}/", guide.fetch('related')],
      'sources' => [["#{here.fetch(:name)} · sončni časi za #{day} (USNO, JSON)", primary_url],
                    ['Javni zemljevidi in prostorski podatki (GURS)', MAPS]]
    }
  end

  # A fixed worked example remains explicit even when a visitor is
  # experimenting with another date higher on the page.
  def self.observation(city_id)
    day = guides.fetch(city_id).fetch('date')
    first, last, title, body = observations.fetch(city_id)
    points = [first, last].map do |time|
      instant = Time.find_zone!(SunEngine::TIME_ZONE).iso8601("#{day}T#{time}:00")
      result = SunEngine.sightline(instant, city_id)
      result.merge(time: time.tr(':', '.'), path: "#{BASE_PATH}#{city_id}/?date=#{day}&time=#{time}#pot-sonca")
    end
    { title:, body:, date: Date.iso8601(day), points: }
  end

  def self.observations
    @observations ||= PlanningNotebook.read_rows('sunlight')
  end
  private_class_method :observations

  def self.description(city_id)
    guides.dig(city_id, 'lead')
  end

  def self.season(city_id)
    guide = guides.fetch(city_id)
    date = Date.iso8601(guide.fetch('date'))
    dates = [date, date + 28].map do |day|
      times = SunEngine.calculate(day, city_id)
      { day:, path: "#{BASE_PATH}#{city_id}/?date=#{day.iso8601}#izracun",
        clocks: times.slice(:civil_dawn, :rise, :solar_noon, :set, :civil_dusk).transform_values { |t| clock(t) },
        minutes: times.fetch(:minutes) }
    end
    { title: guide.fetch('season_heading'), body: guide.fetch('season_text'), dates: }
  end

  def self.guides
    @guides ||= JSON.parse(Rails.root.join('data/astronomy/local_sun_guides_sl.json').read).freeze
  end

  def self.clock(time)
    time.strftime('%H.%M')
  end
  private_class_method :guides, :clock
end
