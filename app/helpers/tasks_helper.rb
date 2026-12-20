module TasksHelper
  PRIORITY_TAG = { 1 => "is-info", 2 => "is-warning", 3 => "is-danger" }.freeze
  # Stored integer -> p1..p4 display number (inverse of the input mapping).
  PRIORITY_LABELS = QuickAdd::PRIORITY_TOKENS.invert.freeze
  # Edit-form options in the p1..p4 convention, urgent first, each mapped to its
  # stored integer. One source of truth: QuickAdd::PRIORITY_TOKENS.
  PRIORITY_SELECT_OPTIONS = QuickAdd::PRIORITY_TOKENS.map { |p, stored| [ "P#{p}", stored ] }.freeze
  # http(s) only, so text never yields a javascript: link. The last character
  # excludes sentence punctuation: "see https://x.example." links x.example.
  # shortcut: a URL that really ends in ")" loses it; balance parens if that bites.
  URL_SPLIT = %r{\b(https?://[^\s<>"]*[^\s<>".,;:!?)\]'])}i

  # Task rows, fragment-cached (one read_multi per page). The rows hold no
  # CSRF token (see layouts/_task_row_forms), so they can be shared across
  # requests. The key must hold every row input: the records, the page the
  # row's return_to points at, and the clock-based parts (overdue shade, and
  # the year that due tags hide). A new input in _task needs a key part here.
  def render_task_rows(tasks)
    clock = row_clock
    render partial: "tasks/task", collection: tasks, cached: ->(task) { task_row_cache_key(task, clock) }
  end

  def task_row_cache_key(task, clock = row_clock)
    [
      row_version(task),
      row_version(task.project),
      task.labels.map { |label| row_version(label) },
      request.script_name,
      request.path,
      overdue_class(task, clock),
      clock.now.year
    ]
  end

  # The clock-based inputs of a row, computed once per page. Speed: per row,
  # Time.current and 1.week.ago cost a fifth of the page.
  RowClock = Struct.new(:now, :week_ago, :month_ago)

  def row_clock(now = Time.current)
    RowClock.new(now, 1.week.ago(now), 1.month.ago(now))
  end

  # id + the raw updated_at column string (microseconds, as SQLite stores
  # it). Speed: cache_key_with_version checks the connection pool on each
  # call, which cost as much as the row render it saved.
  def row_version(record)
    record && "#{record.id}@#{record.updated_at_before_type_cast}"
  end

  ROW_ID = "__row_id__".freeze

  # Every URL one task row needs. Speed: route generation was a quarter of
  # list render time, so each URL shape is generated once per page (route
  # helpers, placeholder id) and each row substitutes its id. The id sits in
  # the path, before return_to, so the first match is always the id.
  def task_row_urls(task, back)
    t = (@task_row_url_templates ||= {})[back] ||= {
      complete: complete_task_path(ROW_ID),
      skip: skip_task_path(ROW_ID),
      destroy: task_path(ROW_ID),
      notes: complete_with_notes_task_path(ROW_ID, return_to: back),
      edit: edit_task_path(ROW_ID, return_to: back),
      start: task_path(ROW_ID, task: { in_progress: true }, return_to: back),
      stop: task_path(ROW_ID, task: { in_progress: false }, return_to: back),
      tomorrow: task_path(ROW_ID, reschedule_to: "tomorrow", return_to: back),
      next_week: task_path(ROW_ID, reschedule_to: "next week", return_to: back)
    }
    id = task.to_param
    due = { task: { due_date: task.due_date.to_s, due_time: task.due_time.to_s } }.to_query
    {
      complete: t[:complete].sub(ROW_ID, id),
      skip: t[:skip].sub(ROW_ID, id),
      destroy: t[:destroy].sub(ROW_ID, id),
      notes: t[:notes].sub(ROW_ID, id),
      edit: t[:edit].sub(ROW_ID, id),
      in_progress: t[task.in_progress? ? :stop : :start].sub(ROW_ID, id),
      tomorrow: "#{t[:tomorrow].sub(ROW_ID, id)}&#{due}",
      next_week: "#{t[:next_week].sub(ROW_ID, id)}&#{due}"
    }
  end

  def format_time(time)
    return unless time
    "#{time.strftime("%b %-d#{year_suffix(time)}")}, #{time_of_day(time)}"
  end

  # Clock time only, no date -- shared by format_time and the creation flash's
  # today/tomorrow phrasing.
  def time_of_day(time)
    time.strftime("%-l:%M %p")
  end

  def due_tag(task)
    return unless task.due_at
    return format_time(task.due_at) unless task.all_day?
    task.due_at.strftime("%b %-d#{year_suffix(task.due_at)}")
  end

  # The recurrence limit for the task row's ↻ tag: " · N left" or " · ends <date>".
  def recurrence_limit_text(task)
    if task.recurrence_remaining
      " · #{task.recurrence_remaining} left"
    elsif task.recurrence_ends_at
      ends = task.recurrence_ends_at
      " · ends #{task.ends_all_day? ? ends.strftime("%b %-d#{year_suffix(ends)}") : format_time(ends)}"
    end
  end

  # p1..p4 display number for a stored priority integer (p1 is most urgent).
  # Single source for the display convention, shared by every priority view.
  def priority_label(priority)
    PRIORITY_LABELS[priority]
  end

  # p4 (stored 0) is baseline and renders no badge; p1..p3 get a colored tag.
  def priority_badge(task)
    cls = PRIORITY_TAG[task.priority]
    cls && tag.span("P#{priority_label(task.priority)}", class: "tag #{cls}")
  end

  # Overdue rows redden with age so the oldest stand out. Nil when not overdue.
  def overdue_class(task, clock = row_clock)
    return unless task.overdue?(clock.now)
    if task.due_at > clock.week_ago then "has-background-danger-light"
    elsif task.due_at > clock.month_ago then "has-background-danger-85"
    else "has-background-danger-80"
    end
  end

  # First line of notes for list rows, with "..." when more text follows.
  # Blank notes render nothing.
  def notes_preview(text)
    notes = text.to_s.strip
    return if notes.empty?
    first, rest = notes.split("\n", 2)
    "#{first.rstrip}#{'...' if rest.present?}"
  end

  # Text with each http(s) URL as a new-tab link. The block renders the text
  # between URLs (default: escaped as-is). Split on a capture group, so odd
  # parts are URLs and even parts are the text around them.
  def linkify(text)
    safe_join(text.to_s.split(URL_SPLIT).each_with_index.filter_map do |part, i|
      if i.odd?
        link_to(part, part, target: "_blank", rel: "noopener noreferrer")
      elsif !part.empty?
        block_given? ? yield(part) : part
      end
    end)
  end

  def priority_select_options
    PRIORITY_SELECT_OPTIONS
  end

  private

  # Single source for the "only show the year when it's not the current
  # year" rule, shared by format_time and due_tag's all-day branch.
  def year_suffix(time)
    time.year == Time.current.year ? "" : ", %Y"
  end
end
