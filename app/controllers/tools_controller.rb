class ToolsController < ApplicationController
  rate_limit to:30,within:1.minute,only:[:contact,:import_ics,:export_ics]
  rescue_from ArgumentError,Date::Error,KeyError,TypeError, with: :bad_input
  def calculate
    type=params[:tool].to_s
    case type
    when 'zodiac'
      d=Date.iso8601(params[:birth_date]);sign=Zodiac.for_date(d)
      @result="#{Zodiac::SIGNS.fetch(sign)}. Meje znamenj so približne; izračun temelji na običajnih datumskih razponih."
    when 'shift'
      from=Date.iso8601(params[:from]);to=Date.iso8601(params[:to]);cycle=params[:cycle].to_s.split(',').map(&:strip)
      raise ArgumentError,'Izberite največ 100 dni in od 1 do 30 oznak v ciklu.' unless to>=from&&(to-from)<100&&cycle.size.between?(1,30)&&cycle.all? { |x|x.length.between?(1,20) }
      entries=(from..to).map.with_index { |d,i| {date:d.iso8601,code:cycle[i%cycle.size],title:cycle[i%cycle.size],person:params[:person].to_s.truncate(80)} }
      return render json:{result:"Razpored je pripravljen. Število dni: #{entries.size}.",entries:entries}
    when 'date'
      from=Date.iso8601(params[:from]);to=Date.iso8601(params[:to])
      difference = (to - from).to_i
      difference += difference.negative? ? -1 : 1 if params[:inclusive] == '1'
      delta=Integer(params[:delta].presence||0)
      shifted=case params[:unit];when 'months' then from>>delta;when 'weeks' then from+delta*7;else from+delta;end
      @result="Razlika: #{I18n.t('day_count_acc',count:difference)}. Celih tednov: #{difference.abs/7}; preostalih dni: #{difference.abs%7}. Datum po premiku: #{I18n.l(shifted)}. Pri premiku po mesecih se dan omeji na zadnji dan ciljnega meseca."
    when 'workdays'
      from=Date.iso8601(params[:from]);to=Date.iso8601(params[:to]);week=Array(params[:weekdays]).map(&:to_i)
      raise ArgumentError,'Izberite vsaj en delovni dan.' if week.empty?||(week-[1,2,3,4,5,6,7]).any?
      hours=Float(params[:hours]);raise ArgumentError,'Dnevne ure morajo biti med 0 in 24.' unless (0..24).cover?(hours)
      v=CalendarEngine.working_days(from,to,weekdays:week,exclude_holidays:params[:exclude_holidays]=='1',include_start:params[:include_start]=='1',include_end:params[:include_end]=='1')
      workdays={calendar_days:v[:calendar_days],working_days:v[:working_days],hours:(v[:working_days]*hours).round(2),excluded_holidays:v[:excluded_holidays].map(&:iso8601)}
      @result="Koledarski dnevi: #{workdays[:calendar_days]}. Delovni dnevi: #{workdays[:working_days]}. Ure: #{workdays[:hours]}. Izločeni prazniki: #{v[:excluded_holidays].map { |d| I18n.l(d) }.join(', ').presence||'ni jih'}."
      return render json:{result:@result,workdays:workdays}
    when 'workday_shift'
      from=Date.iso8601(params[:from]);delta=Integer(params[:delta])
      raise ArgumentError,'Izberite največ 1.000 delovnih dni naprej ali nazaj.' unless (-1000..1000).cover?(delta)
      raise ArgumentError,'Izberite izhodiščni datum med letoma 2026 in 2030.' unless CalendarEngine::INTERACTIVE_YEARS.include?(from.year)
      week=Array(params[:weekdays]).map(&:to_i)
      raise ArgumentError,'Izberite vsaj en delovni dan.' if week.empty?||(week-[1,2,3,4,5,6,7]).any?
      exclude_holidays=params[:exclude_holidays]=='1'
      holidays=if exclude_holidays
        CalendarEngine.work_free_dates(Date.new(2026,1,1),Date.new(2030,12,31))
      else
        []
      end
      target=from;counted=0;skipped=[];direction=delta.negative? ? -1 : 1
      while counted<delta.abs
        target+=direction
        raise ArgumentError,'Izračun bi presegel podprta leta 2026–2030.' unless CalendarEngine::INTERACTIVE_YEARS.include?(target.year)
        next unless week.include?(target.cwday)
        if holidays.include?(target)
          skipped << target
        else
          counted+=1
        end
      end
      shift={start_date:from.iso8601,target_date:target.iso8601,calendar_days:(target-from).to_i.abs,working_days:counted,excluded_holidays:skipped.map(&:iso8601)}
      @result="Datum po delovnih dneh: #{I18n.l(target)}. Odmik: #{shift[:calendar_days]} koledarskih dni."
      return render json:{result:@result,workday_shift:shift}
    when 'vacation'
      year=Integer(params[:year]);budget=Integer(params[:budget]);raise ArgumentError,'Izberite leto 2027–2030 in od 0 do 30 dni dopusta.' unless CalendarEngine::YEARS.include?(year)&&(0..30).cover?(budget)
      @result=CalendarEngine.vacations(year,budget).first(8).map { |o| "#{I18n.l(o[:from])}–#{I18n.l(o[:to])}: prosti dnevi skupaj: #{o[:total]}, poraba dopusta: #{I18n.t('day_count_acc',count:o[:leave])}." }.join("\n")
    when 'countdown'
      date=Date.iso8601(params[:date]);clock=params[:time].presence || '00:00';zone=params[:zone].presence || 'Europe/Ljubljana'
      raise ArgumentError,'Vnesite veljavno uro.' unless clock.match?(/\A(?:[01]\d|2[0-3]):[0-5]\d\z/)
      raise ArgumentError,'Izberite podprt časovni pas.' unless %w[Europe/Ljubljana Europe/London America/New_York Asia/Tokyo UTC].include?(zone)
      h,m=clock.split(':').map(&:to_i);instant=IcsService.local_time(date.year,date.month,date.day,h,m,0,zone)
      return render json:{result:"#{I18n.l(date)} ob #{clock} · #{zone}",countdown:{target:instant.iso8601,server_now:Time.current.iso8601,zone:zone}}
    when 'week','ordinal','leap'
      d=Date.iso8601(params[:date]);@result=case type
      when 'week' then "Teden ISO: #{d.cweek}. Leto ISO: #{d.cwyear}. Od #{I18n.l(d-d.cwday+1)} do #{I18n.l(d-d.cwday+7)}."
      when 'ordinal' then "Dan v letu: #{d.yday}. Preostali dnevi do konca leta: #{Date.new(d.year,12,31).yday-d.yday}."
      when 'leap' then "Leto #{d.year} #{Date.gregorian_leap?(d.year) ? 'je':'ni'} prestopno. Februar ima #{Date.new(d.year,2,-1).day} dni."
      end
    else raise ArgumentError,'Neznano orodje.'
    end
    render json:{result:@result}
  end
  def contact
    raise ArgumentError,'Sporočila ni bilo mogoče shraniti.' if params[:website].present?
    r=ContactMessage.new(params.permit(:name,:email,:message))
    if r.save
      render json:{result:'Sporočilo je shranjeno v uredniškem predalu. Hvala za vaše sporočilo.'}
    else render json:{error:'Preverite ime, e-poštni naslov in sporočilo (najmanj 10 znakov).'},status: :unprocessable_entity
    end
  end
  def export_ics
    raw=params.fetch(:events,[])
    raise ArgumentError,'Dogodki morajo biti seznam.' unless raw.is_a?(Array)
    raise ArgumentError,'Vsak dogodek mora biti zapis s polji.' unless raw.all? { |e|e.respond_to?(:permit) }
    entries=raw.map { |e|e.permit(:uid,:title,:date,:time,:minutes,:end_date,:notes,:repeat).to_h }
    raise ArgumentError,'Največ 500 dogodkov.' if entries.size>500
    send_data IcsService.export(entries),type:'text/calendar; charset=utf-8',filename:'koledar365-moj-koledar.ics'
  end
  def planner_ics
    options=PrintCatalog.normalize(params.require(:options).permit(:type,:year,:month,:date,:leap_policy,entries:[:title,:date,:time,:person,:code,:end_time,:break,:notes,:room,:done]).to_h)
    send_data PlannerCalendar.export(options),type:'text/calendar; charset=utf-8',filename:"koledar365-planer-#{options['type']=='birthday' ? '2027-2030' : options['year']}.ics"
  end
  def import_ics
    render json:{events:IcsService.import(params.require(:ics).to_s)}
  end
  def holidays_ics
    year=Integer(params[:year]);raise ArgumentError,'Leto ni podprto.' unless CalendarEngine::YEARS.include?(year)
    if params[:all]=='1'
      events=ImportantDays.events_in(ImportantDays.period(year, params[:month]))
      events=ImportantDays.filter(events,year:year,month:params[:month],category:params[:category],query:params[:q])
    else
      events=HolidayYear.new(year).filter(month:params[:month],kind:params[:kind],query:params[:q])
    end
    if params[:topic].present?
      events=events.select { |event|event.slug==params[:topic] }
      raise ActiveRecord::RecordNotFound if events.empty?
    end
    if params[:event].present?
      events=events.select { |event| event.key==params[:event] }
      raise ActiveRecord::RecordNotFound if events.empty?
    end
    rows=events.map do |event|
      description=[event.work_free ? 'Dela prost dan' : 'Ni dela prost dan',
        event.state_holiday ? 'Državni praznik' : nil,
        "Vir: #{event.source_url}",'Koledar365 · koledar365.si'].compact.join("\n")
      {'uid'=>event.key,'date'=>event.on.iso8601,'end_date'=>event.ends_on&.to_s,'title'=>event.title,'notes'=>description}
    end
    headers['X-Robots-Tag']='noindex'
    send_data IcsService.export(rows),type:'text/calendar; charset=utf-8',filename:"koledar365-#{params[:all]=='1' ? 'pomembni-dnevi' : 'prazniki'}-#{year}.ics"
  end

  def festival_ics
    event=CalendarEvent.find_by!(category:'festival',slug:params[:slug],on:Date.iso8601(params[:date]))
    headers['X-Robots-Tag']='noindex'
    send_data OccasionCatalog.ics(event),type:'text/calendar; charset=utf-8',filename:"#{event.slug}-#{event.on}.ics"
  end
  def bad_input(e)
    render json:{error:InputError.message(e)},status: :unprocessable_entity
  end
end
