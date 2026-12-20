require "rails_helper"

# Pins each task-row button end to end (rack_test, no JS). The row buttons
# submit through shared page-level forms, so these specs prove the shared
# forms still send the same verb, path, and params as one form per button.
RSpec.describe "Task row actions", type: :system do
  before { driven_by(:rack_test) }

  it "marks a task in progress, then clears it, and stays on the same view" do
    task = Task.create!(title: "row-p")
    visit today_tasks_path

    find("button[aria-label='Mark row-p in progress']").click
    expect(task.reload.in_progress).to be(true)
    expect(page).to have_current_path(today_tasks_path)

    find("button[aria-label='Clear in progress on row-p']").click
    expect(task.reload.in_progress).to be(false)
  end

  it "schedules a timed task for tomorrow as an all-day task" do
    travel_to(Time.zone.local(2026, 8, 17, 10, 0, 0)) do
      task = Task.create!(title: "row-t", due_date: "2026-08-17", due_time: "14:30")
      visit today_tasks_path

      find("button[aria-label='Schedule row-t for tomorrow']").click
      expect(task.reload.due_at).to eq(Time.zone.local(2026, 8, 18))
      expect(task.all_day).to be(true)
      expect(page).to have_current_path(today_tasks_path)
      expect(page).to have_css(".notification.is-success", text: "row-t")
    end
  end

  it "schedules an undated task for next week" do
    travel_to(Time.zone.local(2026, 8, 17, 10, 0, 0)) do
      task = Task.create!(title: "row-w")
      visit tasks_path

      find("button[aria-label='Schedule row-w for next week']").click
      expect(task.reload.due_at.to_date).to eq(Date.new(2026, 8, 24))
    end
  end

  it "skips a recurring task to its next occurrence without logging a completion" do
    travel_to(Time.zone.local(2026, 8, 17, 10, 0, 0)) do
      task = Task.create!(title: "row-s", recurrence: "every day", due_date: "2026-08-17")
      visit tasks_path

      expect {
        find("button[aria-label='Skip row-s to next occurrence']").click
      }.not_to change(CompletedOccurrence, :count)
      expect(task.reload.due_at.to_date).to eq(Date.new(2026, 8, 18))
    end
  end
end
