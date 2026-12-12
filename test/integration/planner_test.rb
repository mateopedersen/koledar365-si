require 'test_helper'
class PlannerIntegrationTest < ActionDispatch::IntegrationTest
  test 'countdown handles valid zones and refuses nonexistent DST time' do
    post '/izracun/',params:{tool:'countdown',date:'2027-03-28',time:'02:30',zone:'Europe/Ljubljana'},as: :json
    assert_response :unprocessable_entity
    post '/izracun/',params:{tool:'countdown',date:'2027-03-28',time:'04:00',zone:'Europe/Ljubljana'},as: :json
    assert_response :success
    assert_equal '2027-03-28T04:00:00+02:00',response.parsed_body.dig('countdown','target')
    post '/izracun/',params:{tool:'countdown',date:'2027-03-28',time:'04:00',zone:'fake/zone'},as: :json
    assert_response :unprocessable_entity
  end
  test 'all planner workbenches expose working edit preview and backup controls' do
    %w[prazen-koledar razpored-izmen solski-urnik rojstnodnevni-koledar dnevni-planer druzinski-planer].each do |slug|
      get "/#{slug}/"
      assert_response :success
      if slug == 'solski-urnik'
        assert_select '[data-school-timetable] [data-tt-lesson]'
        assert_select '[data-tt-lesson] [name=subject]'
        assert_select '[data-tt-board]'
        %w[ics print backup import].each { |control| assert_select "[data-tt-#{control}]" }
        assert_select 'script[type=module][src="/education/timetable-page.mjs"]'
      else
        assert_select '#planner-entry'
        assert_select '#planner-ics'
        assert_select '[data-personal-preview]',15
        assert_select 'script[src*="planners"]'
      end
    end
  end
  test 'student timetable renders its responsive planner beside the complete print gallery' do
    get '/solski-urnik/'
    assert_response :success
    assert_select 'body.student-timetable-page'
    assert_select 'body.gallery-page'
    assert_select 'h1#student-page-title',text:'Šolski urnik za učence in dijake'
    assert_select '[data-student-timetable]'
    assert_select '[data-student-day]',count:5
    assert_select '[data-lesson-form]'
    assert_select '[data-task-form]'
    assert_select '[data-focus-clock]'
    assert_select '[data-ics-from][type=date]'
    assert_select '[data-student-backup]'
    assert_select '.student-print-bridge[hidden]'
    assert_select '.design-section .design-card',count:15
    assert_select '.student-gallery-copy',text:/PDF.*slik.*600 ppi/
    assert_select 'a[href="https://www.gov.si/teme/solski-koledar-za-osnovne-sole/"]'
    assert_select 'link[rel=stylesheet][href*="student_timetable"]'
    assert_select 'script[src*="student_timetable_core"]'
    assert_select 'script[src*="student_timetable"]'
  end
  test 'Slovenian leave planner exposes the annual optimizer and export controls' do
    get '/nacrtovalnik-dopusta/'
    assert_response :success
    assert_select '.vacation-page[data-vacation-planner]'
    assert_select '#vacation-holiday-data[type="application/json"]'
    assert_select 'input[name="year"][value="2027"]'
    assert_select '#vacation-budget[type="range"]'
    assert_select '[data-vacation-plan-list]'
    assert_select '[data-vacation-suggestions]'
    assert_select '[data-vacation-export]'
    assert_select 'script[src*="vacation"]'
    assert_select 'a[href^="https://www.gov.si/teme/drzavni-prazniki-in-dela-prosti-dnevi/"]'
    assert_select '.page-heading',false
  end
  test 'authenticated content management leaves source gated pages held' do
    admin=Admin.create!(email:'test-editor',password:'a-long-test-password-123')
    post '/upravljanje/prijava/',params:{email:admin.email,password:'a-long-test-password-123'}
    assert_redirected_to '/upravljanje/'
    get '/upravljanje/'
    assert_response :success
    page=Page.where(status:'held').first
    post "/upravljanje/stran/#{page.id}/",params:{page:{title:page.title,description:'Opis',status:'published'}}
    assert_equal 'held',page.reload.status
  end
  test 'changing an admin password revokes other sessions for that admin' do
    old_password = 'old-test-password-123'
    new_password = 'new-test-password-456'
    admin = Admin.create!(email: 'session-test-editor', password: old_password)
    other = open_session
    other.post '/upravljanje/prijava/', params: { email: admin.email, password: old_password }
    other.get '/upravljanje/'
    assert_equal 200, other.response.status
    post '/upravljanje/prijava/', params: { email: admin.email, password: old_password }
    post '/upravljanje/geslo/', params: {
      current_password: old_password, password: new_password, password_confirmation: new_password
    }
    assert_redirected_to '/upravljanje/prijava/'
    assert admin.reload.authenticate(new_password)
    other.get '/upravljanje/'
    assert_equal 302, other.response.status
    assert_equal '/upravljanje/prijava/', URI.parse(other.response.location).path
    other.post '/upravljanje/prijava/', params: { email: admin.email, password: new_password }
    other.get '/upravljanje/'
    assert_equal 200, other.response.status
  end
  test 'personal photo preview and exports are session bound' do
    file=Rack::Test::UploadedFile.new(Rails.root.join('public/images/observances/bozic.webp'),'image/webp')
    post '/fotografija/',params:{photo:file}
    assert_response :created
    token=response.parsed_body.fetch('token')
    options={type:'name',year:2028,name:'Črt Špela Žan',design:'min-03',photo_token:token}
    post '/zasebni-predogled/',params:{options:options},as: :json
    assert_response :success
    assert_equal 'image/png',response.media_type
    assert_equal 'private, no-store',response.headers['Cache-Control']
    other=open_session
    other.post '/zasebni-predogled/',params:{options:options},as: :json
    assert_equal 422,other.response.status
    post '/izvozi/',params:{options:options},as: :json
    assert_response :accepted
    request=PrintRequest.find(response.parsed_body['id'])
    assert request.private_file
    assert request.expires_at.future?
    other.get "/izvozi/#{request.id}/"
    assert_equal 404,other.response.status
  end
end

class InputLanguageTest < ActionDispatch::IntegrationTest
  test 'malformed calculator and print inputs return useful Slovene errors' do
    post '/izracun/',params:{tool:'date',from:'2027-01-03',to:'2027-01-01'},as: :json
    assert_response :success
    assert_includes response.parsed_body['result'],'-2 dneva'
    [['2027-01-03', '2027-01-01', '-3 dni'], ['2027-01-01', '2027-01-01', '1 dan'],
     ['2028-02-01', '2028-02-29', '29 dni']].each do |from, to, text|
      post '/izracun/', params: {tool: 'date', from: from, to: to, inclusive: '1'}, as: :json
      assert_response :success
      assert_includes response.parsed_body['result'], "Razlika: #{text}."
    end
    post '/izracun/',params:{tool:'date',from:'wrong',to:'2027-01-01'},as: :json
    assert_response :unprocessable_entity
    assert_equal 'Vnesite veljaven datum.',response.parsed_body['error']
    post '/izracun/',params:{tool:'date',from:'2027-01-01',to:'2027-01-02',delta:['wrong']},as: :json
    assert_response :unprocessable_entity
    assert_includes response.parsed_body['error'],'Preverite obliko'
    post '/izvozi/',params:{options:{year:['wrong']}},as: :json
    assert_response :unprocessable_entity
    post '/ics/izvoz/',params:{events:['wrong']},as: :json
    assert_response :unprocessable_entity
  end
end
