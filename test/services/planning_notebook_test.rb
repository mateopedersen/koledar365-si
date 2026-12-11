require 'test_helper'

class PlanningNotebookTest < ActiveSupport::TestCase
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

  test 'moon series use matching data sets and sunsets are local' do
    assert_equal 'phases', PlanningNotebook.for('/lunin-koledar/2026/december/').fetch(:kind)
    assert_equal 7, PlanningNotebook.for('/lunin-koledar/2028/februar/').fetch(:options).size
    city = PlanningNotebook.for('/soncni-vzhod-in-zahod/koper/').fetch(:options)
    assert_equal 12, city.size
    reference = SunEngine.calculate(Date.new(2027,7,15),'koper')[:set]
    assert_equal reference.strftime('%H.%M'), city[6][1][2].last
    assert_equal (reference - 90.minutes).strftime('%H.%M'), city[6][1][0].last
  end
end
