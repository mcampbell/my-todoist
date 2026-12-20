class Task < ApplicationRecord
  belongs_to :project, optional: true
  has_many :task_labels, dependent: :destroy
  has_many :labels, through: :task_labels

  validates :title, presence: true
  validates :priority, inclusion: { in: 0..3 }
  validate :recurrence_must_be_parseable
  validates :recurrence_remaining,
            # Cap: a value past SQLite's 64-bit range raises at save (500) instead of failing validation.
            numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 10_000, allow_nil: true }
  validate :one_recurrence_limit
  validate :ends_on_or_after_next_occurrence
  before_validation :compose_recurrence_ends_at, if: -> { @ends_on_assigned }
  before_validation { self.recurrence_remaining = self.recurrence_ends_at = nil if recurrence.blank? }

  scope :ordered, -> { order(Arel.sql("in_progress DESC, due_at ASC NULLS LAST, created_at DESC")) }
  scope :due_today_or_undated, -> { where("due_at <= ? OR due_at IS NULL", Time.current.end_of_day) }
  scope :due_between, ->(range) { where(due_at: range) }
  # A timed task is overdue once its time passes; an all-day task only once
  # the whole day has passed (its due_at sits at midnight).
  scope :overdue, -> {
    where("(all_day = ? AND due_at < ?) OR (all_day = ? AND due_at < ?)",
          false, Time.current, true, Time.current.beginning_of_day)
  }

  # now: list views pass one time for the whole page (TasksHelper#row_clock).
  def overdue?(now = Time.current)
    return false if due_at.blank?

    due_at < (all_day? ? now.beginning_of_day : now)
  end

  def recurrence=(value)
    super(value.presence)
  end

  def complete!(completion_notes: nil)
    with_lock do
      reload
      snapshot = CompletedOccurrence.create!(
        task_title: title,
        notes: notes,
        completion_notes: completion_notes.presence,
        project_name: project&.name,
        priority: priority,
        label_names: labels.pluck(:name).sort_by { |n| n.downcase }.join(", "),
        due_at: due_at,
        all_day: all_day,
        completed_at: Time.current
      )
      # The next occurrence starts fresh; advance's update! saves this too.
      self.in_progress = false
      if recurrence.blank? || recurrence_remaining == 1
        destroy!
      else
        advance_to_next_occurrence!(remaining: recurrence_remaining && recurrence_remaining - 1)
      end
      snapshot
    end
  end

  # Move a recurring task in place to its next natural occurrence, without
  # logging a CompletedOccurrence. Raises for a task with no recurrence.
  def skip!
    raise ArgumentError, "task has no recurrence to skip" if recurrence.blank?

    with_lock do
      reload
      advance_to_next_occurrence!
    end
  end

  def due_date=(value)
    @due_date_assigned = true
    @due_date = value
  end

  def due_date
    @due_date || due_at&.to_date&.iso8601
  end

  attr_writer :due_time

  def due_time
    @due_time || (due_at.present? && !all_day? ? due_at.strftime("%H:%M") : nil)
  end

  before_validation :compose_due_at, if: -> { @due_date_assigned }

  # Edit-form fields for recurrence_ends_at, mirroring due_date/due_time. A
  # date alone ends at the close of that day (23:59:59, as QuickAdd stores it).
  def ends_on_date=(value)
    @ends_on_assigned = true
    @ends_on_date = value
  end

  def ends_on_date
    @ends_on_date || recurrence_ends_at&.to_date&.iso8601
  end

  attr_writer :ends_on_time

  def ends_on_time
    @ends_on_time || (recurrence_ends_at && !ends_all_day? ? recurrence_ends_at.strftime("%H:%M") : nil)
  end

  def ends_all_day?
    recurrence_ends_at&.strftime("%T") == "23:59:59"
  end

  private

  # Steps due_at to the recurrence rule's next occurrence, in place, or ends
  # the series (destroy!) when that occurrence lands past recurrence_ends_at.
  # Shared by #complete! (recurring case) and #skip!.
  def advance_to_next_occurrence!(remaining: recurrence_remaining)
    rule = Recurrence.parse(recurrence)
    # When the next occurrence was rescheduled off the pattern, its true
    # phase (date, time, all_day) sits in recurrence_anchor_*; step from
    # that so the reschedule moved this one occurrence only. The anchor
    # is cleared here and in TasksController when an edit redefines the
    # schedule -- no callback (single-user app).
    anchor         = recurrence_anchor_at || due_at || Time.current
    anchor_all_day = recurrence_anchor_at ? recurrence_anchor_all_day == true : all_day
    next_due = rule.next_from(due_at: anchor, now: Time.current)
    # A rolling recurrence reschedules from the completion clock time, so an
    # all-day task's next occurrence would otherwise pick up whatever time it
    # happened to be completed at. all_day tasks have no time to preserve, so
    # floor to the date only and keep all_day as it was -- unless the
    # recurrence is sub-day (hour/minute): flooring that would stall the task
    # at the same midnight forever, so let it become timed instead (an
    # all-day task recurring every N minutes makes no sense as all-day in the
    # first place).
    sub_day = rule.unit.in?(%i[hour minute])
    next_due = next_due.beginning_of_day if anchor_all_day && !sub_day
    # Past the end date, the series is over. complete! has already logged
    # this occurrence; skip! logs nothing.
    return destroy! if recurrence_ends_at && next_due > recurrence_ends_at

    update!(due_at: next_due, all_day: anchor_all_day && !sub_day,
            recurrence_anchor_at: nil, recurrence_anchor_all_day: nil,
            recurrence_remaining: remaining)
  end

  def one_recurrence_limit
    errors.add(:base, "use one ending: a date or a count") if recurrence_ends_at && recurrence_remaining
  end

  def ends_on_or_after_next_occurrence
    return unless recurrence_ends_at && due_at && recurrence_ends_at < due_at

    errors.add(:base, "the task ends before its next occurrence")
  end

  def compose_recurrence_ends_at
    if @ends_on_date.blank?
      self.recurrence_ends_at = nil
      return
    end

    date = Date.iso8601(@ends_on_date)
    self.recurrence_ends_at =
      if @ends_on_time.present?
        time = Time.zone.parse(@ends_on_time)
        date.in_time_zone.change(hour: time.hour, min: time.min)
      else
        date.in_time_zone.end_of_day.change(usec: 0)
      end
  rescue ArgumentError, TypeError, Date::Error
    errors.add(:recurrence_ends_at, "is invalid")
  end

  def recurrence_must_be_parseable
    return if recurrence.blank?
    Recurrence.parse(recurrence)
  rescue Recurrence::InvalidError
    errors.add(:recurrence, "is invalid")
  end

  def compose_due_at
    if @due_date.blank?
      self.due_at = nil
      self.all_day = false
      return
    end

    date = Date.parse(@due_date)
    if @due_time.present?
      time = Time.zone.parse(@due_time)
      self.due_at = date.in_time_zone.change(hour: time.hour, min: time.min)
      self.all_day = false
    else
      self.due_at = date.in_time_zone.beginning_of_day
      self.all_day = true
    end
  rescue ArgumentError, TypeError
    errors.add(:due_at, "is invalid")
  end
end
