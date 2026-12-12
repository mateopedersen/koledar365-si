class CalendarEngine
  YEARS = (2027..2030).to_a.freeze
  # Full pre-rendered catalog years remain unchanged; interactive tools also
  # cover the current year, including dates before the original October bridge.
  INTERACTIVE_YEARS = (2026..2030).to_a.freeze
  MONTHS = %w[januar februar marec april maj junij julij avgust september oktober november december].freeze
  DAYS = %w[ponedeljek torek sreda četrtek petek sobota nedelja].freeze
  SHORT_DAYS = %w[pon tor sre čet pet sob ned].freeze
  def self.easter(year)
    a=year%19; b=year/100; c=year%100; d=b/4; e=b%4; f=(b+8)/25; g=(b-f+1)/3
    h=(19*a+b-d-g+15)%30; i=c/4; k=c%4; l=(32+2*e+2*i-h-k)%7; m=(a+11*h+22*l)/451
    v=h+l-7*m+114
    Date.new(year,v/31,v%31+1)
  end
  def self.rule_dates(rule,year)
    case rule['kind']
    when 'fixed' then rule['days'].map { |d| Date.new(year,rule['month'],d) }
    when 'gregorian_easter' then rule['offsets_days'].map { |d| easter(year)+d }
    when 'first_sunday_advent'
      christmas=Date.new(year,12,25); [christmas-((christmas.wday+6)%7+1)-21]
    when 'last_sunday' then rule['months'].map { |m| d=Date.new(year,m,-1); d-d.wday }
    else []
    end
  end
  def self.weeks(year,month)
    first=Date.new(year,month,1); last=Date.new(year,month,-1)
    ((first-(first.cwday-1))..(last+(7-last.cwday))).to_a.each_slice(7).to_a
  end
  def self.statutory_work_free_events(year)
    statutory_events(year, free_only: true)
  end

  def self.statutory_events(year, free_only: false)
    source=@statutory_source ||= PackageImporter.read('slovenia-localisation')
    source.fetch('holiday_definitions').flat_map do |row|
      next [] if free_only && !row['work_free']
      # ZPDPD-I entered into force on 17 October 2026. The first statutory
      # observance on 7 August was therefore after the end of the 2026 list.
      next [] if row.fetch('id') == 'dan-triglava' && year < 2027
      rule_dates(row.fetch('rule'),year).map do |date|
        {key:"legal:#{row.fetch('id')}:#{date.iso8601}",slug:row.fetch('id'),title:row.fetch('name_sl'),on:date,
         category:'legal',work_free:row.fetch('work_free'),state_holiday:row.fetch('state_holiday'),
         source_url:source.fetch('sources').fetch('law').fetch('url')}
      end
    end.sort_by { |row| row.fetch(:on) }
  end
  def self.work_free_dates(from,to)
    dates=CalendarEvent.where(on:from..to,work_free:true).pluck(:on)
    if from.year<=2026 && to.year>=2026
      dates+=statutory_work_free_events(2026).map { |row| row.fetch(:on) }.select { |date| date.between?(from,to) }
    end
    dates.uniq.sort
  end
  def self.working_days(from,to,weekdays: [1,2,3,4,5], exclude_holidays: true, include_start: true, include_end: true)
    raise ArgumentError,'Končni datum mora biti po začetnem datumu.' if to<from
    raise ArgumentError,'Izberite obdobje med letoma 2026 in 2030.' unless INTERACTIVE_YEARS.include?(from.year) && INTERACTIVE_YEARS.include?(to.year)
    days=(from..to).to_a
    days.delete(from) unless include_start; days.delete(to) unless include_end
    holidays=exclude_holidays ? work_free_dates(from,to) : []
    working=days.select { |d| weekdays.include?(d.cwday) && !holidays.include?(d) }
    {calendar_days: days.size, working_days: working.size, dates: working, excluded_holidays: holidays.select { |d| days.include?(d)&&weekdays.include?(d.cwday) }}
  end
  # The split-year planner bridges days that are already free. A single
  # continuous holiday may also start or finish on a booked workday.
  def self.break_windows(year, budget, bridge_only: false)
    raise ArgumentError, 'Nepodprto leto.' unless INTERACTIVE_YEARS.include?(year)
    raise ArgumentError, 'Izberite od 0 do 30 dni dopusta.' unless budget.is_a?(Integer) && (0..30).cover?(budget)
    first = Date.new(year, 1, 1)
    last = Date.new(year, 12, 31)
    holidays = work_free_dates(first, last).to_set
    dates = (first..last).to_a
    options = []
    dates.each_with_index do |start, i|
      next if bridge_only && start.cwday < 6 && !holidays.include?(start)
      leave = []
      weekend = false
      i.upto(dates.length - 1) do |j|
        finish = dates.fetch(j)
        weekend ||= finish.cwday >= 6
        working = finish.cwday < 6 && !holidays.include?(finish)
        leave << finish if working
        break if leave.size > budget
        next if j - i < 2 || !weekend || (bridge_only && working)

        options << { from: start, to: finish, leave: leave.size, leave_dates: leave.dup, total: j - i + 1 }
      end
    end
    options.sort_by { |o| [-o[:total], o[:leave], o[:from]] }
  end

  def self.vacations(year, budget)
    break_windows(year, budget, bridge_only: true).uniq { |o| [o[:from], o[:leave]] }.first(20)
  end
end
