require "rails_helper"

# Task rows are fragment-cached (perform_caching is off in the rest of the
# suite). Each example changes one input of the row and expects the page to
# show it, so a missing cache-key part fails here as a stale row.
RSpec.describe "Task row fragment cache", type: :request do
  around do |example|
    ActionController::Base.perform_caching = true
    Rails.cache.clear
    example.run
  ensure
    ActionController::Base.perform_caching = false
    Rails.cache.clear
  end

  def row(title)
    Capybara.string(response.body).find("tr", text: title)
  end

  it "shows a renamed label" do
    label = Label.create!(name: "old-label")
    Task.create!(title: "labeled", labels: [ label ])
    get tasks_path
    label.update!(name: "new-label")
    get tasks_path
    expect(row("labeled")).to have_css(".tag", text: "new-label")
  end

  it "shows an added label" do
    task = Task.create!(title: "grows")
    get tasks_path
    task.labels << Label.create!(name: "added")
    get tasks_path
    expect(row("grows")).to have_css(".tag", text: "added")
  end

  it "shows a renamed project's new tint" do
    project = Project.create!(name: "Alpha")
    Task.create!(title: "tinted", project: project)
    get project_tasks_path(project)
    project.update!(name: "Bravo")
    get project_tasks_path(project)
    tint = ApplicationController.helpers.project_tint(project)
    expect(row("tinted")[:style]).to eq("background-color: #{tint}")
  end

  it "reddens a row once it becomes overdue, with no change to the task" do
    travel_to(Time.zone.local(2026, 8, 17, 10, 0)) do
      Task.create!(title: "ticking", due_date: "2026-08-17", due_time: "11:00")
      get tasks_path
      expect(row("ticking")[:class]).to be_nil
    end
    travel_to(Time.zone.local(2026, 8, 17, 12, 0)) do
      get tasks_path
      expect(row("ticking")[:class]).to eq("has-background-danger-light")
    end
  end

  it "adds the year to the due tag once the year turns" do
    travel_to(Time.zone.local(2026, 12, 31, 10, 0)) do
      Task.create!(title: "new-year", due_date: "2027-01-02")
      get tasks_path
      expect(row("new-year")).to have_css(".tag", text: "Jan 2, 2027")
    end
    travel_to(Time.zone.local(2027, 1, 1, 10, 0)) do
      get tasks_path
      expect(row("new-year")).to have_css(".tag", text: /\AJan 2\z/)
    end
  end

  it "points return_to at the page that renders the row" do
    Task.create!(title: "anywhere")
    get tasks_path
    get today_tasks_path
    edit = row("anywhere").find("a[aria-label='Edit anywhere']")[:href]
    expect(edit).to end_with("return_to=%2Ftasks%2Ftoday")
  end

  it "shows an edit to the task itself" do
    task = Task.create!(title: "before")
    get tasks_path
    task.update!(title: "after", in_progress: true)
    get tasks_path
    expect(row("after")[:class]).to eq("task-in-progress")
  end

  it "reads every row from the cache on a repeat visit" do
    3.times { |i| Task.create!(title: "hit #{i}") }
    get tasks_path
    hits = []
    counter = ->(event) { hits.concat(event.payload[:hits]) }
    ActiveSupport::Notifications.subscribed(counter, "cache_read_multi.active_support") { get tasks_path }
    expect(hits.size).to eq(3)
  end
end
