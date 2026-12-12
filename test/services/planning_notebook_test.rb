require 'test_helper'

class PlanningNotebookTest < ActiveSupport::TestCase
  test 'workday examples distinguish calendar bounds, paid days and hours on each monthly page' do
    (2027..2030).each do |year|
      EditorialNote::MONTH_NAMES.each_with_index do |month, index|
        path = "/delovni-dnevi/#{year}/#{month}/"
        note = EditorialNote.for(path)
        paragraphs = note.fetch('paragraphs')
        sample = note.fetch('shift')
        params = sample.fetch(:params)
        from, to = params.values_at(:from, :to).map { |s| Date.iso8601(s) }
        assert_equal (from..to).to_a, sample[:dates].map(&:first)
        assert_equal [year, index + 1], [from.year, from.month]
        assert_equal [year, index + 1], [to.year, to.month]
        assert_equal 1, params.fetch(:holidays)
        dates = CalendarEngine.working_days(from, to, weekdays: params[:weekdays].split(',').map(&:to_i)).fetch(:dates)
        assert_equal dates, sample[:dates].filter_map { |day, state| day if state.end_with?(' h') }
        first = Date.new(year, index + 1, 1)
        days = CalendarEngine.working_days(first, first.end_of_month).fetch(:working_days)
        assert_includes paragraphs.first, I18n.t('work_days', count: days), path
        assert_match(/Od 1\. \p{L}+ /, paragraphs.first, path)
        assert_match(/\d+(,\d+)? h na dan = \d+(,\d+)? h\./, paragraphs.join(' '), path)
      end
    end
  end

  test 'topic and festival records have a single destination and match their collections' do
    assert_equal OccasionCatalog.festivals.map { |entry| entry.fetch('slug') }.sort, PlanningNotebook.visits.keys.sort
    assert_equal 101, PlanningNotebook.days.size
    assert_equal PlanningNotebook.days.size, PlanningNotebook.days.values.map(&:second).uniq.size
    assert_equal PlanningNotebook.examples.size, PlanningNotebook.examples.values.map(&:second).uniq.size
    paths = Page.pluck(:path) + SunEngine::CITIES.keys.map { |id| "/soncni-vzhod-in-zahod/#{id}/" }
    (PlanningNotebook.days.values + PlanningNotebook.examples.values).each do |values|
      target = values.fetch(2)
      assert paths.include?(target) || target == '#pravila' || target == 'https://science.nasa.gov/eclipses/safety/' || target == '/fotografije-in-licence/', "Unknown plan target #{target}"
    end
  end

  test 'public holiday on a weekend counts only once and can suppress a Saturday meeting' do
    assert_equal 21, PlanningNotebook.for('/delovni-dnevi/2027/maj/').fetch(:capacity)
    cases = PlanningNotebook.for('/koledar/2027/maj/').fetch(:options)
    assert_equal '4 od 5', cases.fetch(5).last.first.last
    assert_equal '1.5.', cases.fetch(5).last.last.last
    assert_equal '5 od 5', cases.first.last.first.last
  end

  test 'free time is consecutive, in range and constrained by the allowance' do
    result = PlanningNotebook.for('/').fetch(:options)
    assert_equal 6, result.size
    assert_equal '3', result[0][1][0][1]
    assert_equal '9', result[4][1][0][1]
    assert result.map { |_n, rows| rows.first.last.to_i }.each_cons(2).all? { |a,b| b >= a }
    assert_equal 4, PlanningNotebook.for('/podaljsani-vikendi/2028/').fetch(:options).size
  end

  test 'leap months and ISO years are not interchangeable' do
    tuesday = PlanningNotebook.for('/koledar/2028/februar/').fetch(:options)[1].last
    assert_equal '4 od 5', tuesday.first.last
    assert_equal '8.2.', tuesday.last.last
    assert_includes PlanningNotebook.for('/tedenski-koledar/2026/').fetch(:rows).last.first, '53.'
    assert_includes PlanningNotebook.for('/tedenski-koledar/2027/').fetch(:lead), '4. januarja'
  end

  test 'every collection has a specific example and an accurate weekly export' do
    leads = []
    (2026..2030).each do |year|
      [nil, *(year == 2026 ? (10..12) : (1..12))].each do |month|
        suffix = [year, month && CalendarEngine::MONTHS.fetch(month-1)].compact.join('/')
        plan = PlanningNotebook.for("/koledar/#{suffix}/")
        moon = PlanningNotebook.for("/lunin-koledar/#{suffix}/")
        leads.push(plan.fetch(:lead), moon.fetch(:lead))
        first, last = Date.new(year, month || 1, 1), Date.new(year, month || 12, -1)
        closed = CalendarEngine.work_free_dates(first, last)
        plan.fetch(:sessions).each_with_index do |schedule, i|
          expected = (first..last).select { |date| date.cwday == i+1 && !closed.include?(date) }
          assert_equal expected.map(&:iso8601), schedule
        end
        assert_includes 0..6, plan.fetch(:selected)
        assert_includes 0..6, moon.fetch(:selected) if year > 2026
        next if year == 2026 && month
        leads << PlanningNotebook.period(year, month).fetch(:work)
        assert_equal CalendarEngine.working_days(first, last).fetch(:dates).size,
                     PlanningNotebook.for("/delovni-dnevi/#{suffix}/").fetch(:capacity)
      end
    end
    assert_equal 165, leads.uniq.size
    assert leads.all? { |lead| lead.length > 75 }
  end

  test 'each solar guide links to the two calculations for its own date' do
    guides = JSON.parse(Rails.root.join('data/astronomy/local_sun_guides_sl.json').read)
    assert_equal SunEngine::CITIES.keys.sort, guides.keys.sort
    guides.each do |id, guide|
      comparison = SunLocalEditorial.for(id).fetch('paragraphs').join(' ')
      date = Date.iso8601(guide.fetch('date'))
      [id, guide.fetch('peer')].each do |city|
        assert_includes comparison, "/soncni-vzhod-in-zahod/#{city}/?date=#{date}#izracun"
        reference = SunEngine.calculate(date, city)
        assert_includes comparison, reference.fetch(:rise).strftime('%H.%M')
        assert_includes comparison, reference.fetch(:set).strftime('%H.%M')
      end
    end
  end

  test 'the two dates in each local light study agree with its own solar chart' do
    cities = SunEngine::CITIES.keys
    assert_equal cities.size, cities.map { |id| SunLocalEditorial.description(id) }.compact.uniq.size
    studies = cities.index_with { |id| SunLocalEditorial.season(id) }
    %i[title body].each { |key| assert_equal cities.size, studies.values.pluck(key).uniq.size }
    studies.each do |id, study|
      first, last = study.fetch(:dates)
      assert_equal first[:day] + 28, last[:day]
      study[:dates].each do |example|
        day = example.fetch(:day)
        engine = SunEngine.calculate(day, id)
        assert_equal "/soncni-vzhod-in-zahod/#{id}/?date=#{day.iso8601}#izracun", example[:path]
        assert_equal engine.fetch(:minutes), example[:minutes]
        example[:clocks].each do |key, time|
          assert_equal engine.fetch(key).strftime('%H.%M'), time
        end
      end
    end
  end

  test 'all cities have individual observation questions and two testable solar positions' do
    keys = SunEngine::CITIES.keys
    assert_equal keys.sort, PlanningNotebook.read_rows('sunlight').keys.sort
    examples = keys.map { |city| SunLocalEditorial.observation(city) }
    %i[title body].each { |field| assert_equal keys.size, examples.pluck(field).uniq.size }
    keys.zip(examples).each do |city, example|
      first, last = example.fetch(:points)
      assert_operator first.fetch(:time), :<, last.fetch(:time)
      [first, last].each do |point|
        assert_includes point.fetch(:path), "/#{city}/?date=#{example.fetch(:date)}&time=#{point.fetch(:time).tr('.', ':')}#pot-sonca"
        assert_operator point.fetch(:altitude), :>=, 5
        assert_operator point.fetch(:azimuth), :>, 0
        assert_operator point.fetch(:azimuth), :<, 360
        assert_in_delta 1, point.fetch(:shadow) * Math.tan(point.fetch(:altitude) * Math::PI / 180.0), 1e-8
      end
    end
    assert_nil SunEngine.sightline(Time.utc(2027,12,1), 'maribor')[:shadow]
  end

  test 'image download labels preserve format names in explanatory copy' do
    require Rails.root.join('lib/image_format_labels')
    guidance = 'V obliki WebP. Naložite JPG, PNG ali WebP. Pretvorba v WebP. Slika WebP'
    assert_equal guidance, ImageFormatLabels.localize(guidance)
    assert_equal 'Prenesi sliko', ImageFormatLabels.localize('Prenesi WebP')
    assert_equal 'Štiri predloge v formatih PDF in WebP.', ImageFormatLabels.localize('Štiri predloge PDF in WebP.')
  end

  test 'moon series use matching data sets and sunsets are local' do
    assert_equal 'phases', PlanningNotebook.for('/lunin-koledar/2026/december/').fetch(:kind)
    assert_equal 7, PlanningNotebook.for('/lunin-koledar/2028/februar/').fetch(:options).size
    city = PlanningNotebook.for('/soncni-vzhod-in-zahod/koper/').fetch(:options)
    assert_equal 12, city.size
    reference = SunEngine.calculate(Date.new(2027,7,15),'koper')[:set]
    assert_equal reference.strftime('%H.%M'), city[6][1][2].last
    assert_equal (reference - 90.minutes).strftime('%H.%M'), city[6][1][0].last
  end
  test 'all eighteen annual pages answer a different question and use the matching introduction' do
    records = PlanningNotebook.annual_cases
    assert_equal 18, records.size
    assert_equal 18, records.values.map(&:first).uniq.length
    assert_equal 18, records.values.map(&:second).uniq.length
    records.each do |path, (intro, title, first, second)|
      assert_includes intro, path.split('/').last
      route = "/#{path}/"
      note = EditorialNote.for(route)
      assert_equal title, note.fetch('title')
      assert_equal [first, second], note.fetch('paragraphs')
      assert_equal intro, PageMetadata.description(Page.find_by!(path: route), year: path.split('/').last.to_i)
      assert note.fetch('sources').all? { |key| EditorialCatalog.sources.key?(key) }
    end
  end

  test 'calendar allowance and single-trip day views use the same dates, even for long breaks' do
    assert_equal [7, 6, 10, 13, 12], (2026..2030).map { |y| CalendarEngine.work_free_dates(Date.new(y,1,1), Date.new(y,12,31)).count { |d| d.cwday < 6 } }
    (2027..2030).each do |year|
      periods = CalendarEngine.break_windows(year, 1)
      choice = periods.first
      assert_equal({2027 => 4, 2028 => 6, 2029 => 6, 2030 => 5}.fetch(year), choice[:total])
      assert_equal 1, choice[:leave]
      assert_equal CalendarEngine.working_days(choice[:from], choice[:to]).fetch(:dates), choice[:leave_dates]
      assert_equal 4, PlanningNotebook.breaks(year, season: true).fetch(:planner_links).uniq.size
      assert_operator CalendarEngine.vacations(year, 30).first[:total], :>, 32
    end
    assert_raises(ArgumentError) { CalendarEngine.break_windows(2028, 31) }
  end
  test '2026 includes working holidays in spring but not the later Triglav amendment' do
    days = CalendarEngine.statutory_events(2026)
    assert_equal 22, days.size
    assert_equal %w[06-08 08-17 09-15 09-23 10-25 11-10 11-23], days.reject { |e| e[:work_free] }.map { |e| e[:on].strftime('%m-%d') }
    assert_equal 23, CalendarEngine.statutory_events(2027).size
    assert_equal Date.new(2027,8,7), CalendarEngine.statutory_events(2027).find { |e| e[:slug] == 'dan-triglava' }.fetch(:on)
  end
end
