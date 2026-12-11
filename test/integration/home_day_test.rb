require 'test_helper'

class HomeDayTest < ActionDispatch::IntegrationTest
  test 'the next statutory day off can fall beyond the three nearest holidays' do
    travel_to Time.zone.local(2027, 8, 17, 11, 0) do
      get '/'
      assert_response :success
      assert_select 'main [data-local-today][datetime="2027-08-17"]'
      assert_select '.left-panel a.upcoming', count: 3
      assert_select '.home-header-spotlight time[datetime="2027-10-31"]', count: 1
      assert_select '.feature--holiday time[datetime="2027-10-31"]', count: 1
    end
  end

  test 'December work totals distinguish the Gregorian year and ISO week year' do
    get '/delovni-dnevi/2030/december/'
    assert_select 'table caption', text: /Delovni tedni/
    assert_select 'tbody th[scope=row]', text: '1 (2031)'
    assert_select '.gallery-context a.button[href*="from=2030-12-01"][href*="to=2030-12-31"]'
    assert_select '[data-available="20"]', count: 1
  end
end
