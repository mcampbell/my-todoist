require "rails_helper"

RSpec.describe "Tasks", type: :request do
  describe "GET /tasks" do
    it "lists active task titles" do
      Task.create!(title: "buy milk")
      get tasks_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("buy milk")
    end

    it "renders each task title as a link to its edit page, carrying return_to" do
      task = Task.create!(title: "buy milk")
      get tasks_path
      link = Capybara.string(response.body).find_link("buy milk")
      expect(link[:href]).to eq(edit_task_path(task, return_to: tasks_path))
      expect(link[:class]).to include("task-title")
    end

    it "links a URL in the title out, and the text around it to the edit page" do
      task = Task.create!(title: "read https://a.example/x today")
      get tasks_path
      page = Capybara.string(response.body)
      expect(page.find_link("https://a.example/x")[:href]).to eq("https://a.example/x")
      edit_links = page.all("a.task-title")
      expect(edit_links.map(&:text)).to eq([ "read ", " today" ])
      expect(edit_links.map { |a| a[:href] }.uniq).to eq([ edit_task_path(task, return_to: tasks_path) ])
    end

    it "links a URL in the notes preview" do
      Task.create!(title: "buy milk", notes: "list at https://a.example/list\nsecond line")
      get tasks_path
      link = Capybara.string(response.body).find(".task-notes a")
      expect(link[:href]).to eq("https://a.example/list")
      expect(link[:target]).to eq("_blank")
    end

    it "points the title link's return_to at the originating view" do
      Task.create!(title: "call mum", due_at: Time.current)
      get today_tasks_path
      link = Capybara.string(response.body).find_link("call mum")
      expect(link[:href]).to end_with("return_to=#{CGI.escape(today_tasks_path)}")
    end

    it "orders by due_at asc with NULLs last, created_at desc breaking ties" do
      no_due   = Task.create!(title: "no-due")
      tomorrow = Task.create!(title: "tomorrow", due_at: 1.day.from_now)
      today    = Task.create!(title: "today", due_at: Time.current)
      tie_old  = Task.create!(title: "tie-old", due_at: Time.new(2030, 1, 1, 9))
      tie_new  = Task.create!(title: "tie-new", due_at: Time.new(2030, 1, 1, 9))

      get tasks_path
      order = %w[today tomorrow tie-new tie-old no-due].map { |t| response.body.index(t) }
      expect(order).to eq(order.sort)
    end

    it "hides the time on an all-day task's due tag" do
      travel_to(Time.zone.local(2030, 1, 1)) do
        Task.create!(title: "t", all_day: true, due_at: Time.zone.local(2030, 6, 5).beginning_of_day)
        get tasks_path
        expect(response.body).to include(%(>Jun 5<))
        expect(response.body).not_to match(/Jun 5, \d/)
      end
    end

    it "shows the time on a timed task's due tag" do
      travel_to(Time.zone.local(2030, 1, 1)) do
        Task.create!(title: "t", all_day: false, due_at: Time.zone.local(2030, 6, 5, 14, 30))
        get tasks_path
        expect(response.body).to include("Jun 5, 2:30 PM")
      end
    end

    it "includes the year on a due tag when the due date isn't the current year" do
      travel_to(Time.zone.local(2026, 1, 1)) do
        Task.create!(title: "t", all_day: false, due_at: Time.zone.local(2030, 6, 5, 14, 30))
        get tasks_path
        expect(response.body).to include("Jun 5, 2030, 2:30 PM")
      end
    end

    it "shows a skip-to-next-occurrence button for a recurring task" do
      Task.create!(title: "water plants", recurrence: "every day")
      get tasks_path
      expect(response.body).to include("aria-label=\"Skip water plants to next occurrence\"")
    end

    it "hides the skip-to-next-occurrence button for a point-in-time task" do
      Task.create!(title: "one-off")
      get tasks_path
      expect(response.body).not_to include("aria-label=\"Skip one-off to next occurrence\"")
    end

    it "adds hover-text tooltips to the skip, edit, and delete buttons" do
      Task.create!(title: "water plants", recurrence: "every day")
      get tasks_path
      expect(response.body).to include("title=\"Move forward\"")
      expect(response.body).to include("title=\"Edit\"")
      expect(response.body).to include("title=\"Delete\"")
    end

    it "shows an in-progress toggle that marks, and a grey row that shows, in-progress tasks" do
      Task.create!(title: "idle")
      Task.create!(title: "busy", in_progress: true, due_at: 1.day.ago)
      get tasks_path
      page = Capybara.string(response.body)
      expect(page).to have_css("tr.task-in-progress", text: "busy")
      expect(page).not_to have_css("tr.has-background-danger-light", text: "busy")
      expect(page).not_to have_css("tr.task-in-progress", text: "idle")
      expect(page).to have_css(%(button[aria-label="Mark idle in progress"][aria-pressed="false"]), text: "P")
      expect(page).to have_css(%(button[aria-label="Clear in progress on busy"][aria-pressed="true"]), text: "P")
    end

    # Speed: a form per button cost one CSRF HMAC each (5 per row). Rows now
    # point their buttons at shared page-level forms via form/formaction.
    it "renders task rows without a form per button" do
      task = Task.create!(title: "shared", recurrence: "every day")
      get tasks_path
      page = Capybara.string(response.body)
      expect(page).to have_no_css("tr form")
      expect(page).to have_css(%(button[aria-label="Complete shared"][form="task-row-patch"][formaction="#{complete_task_path(task)}"]))
      expect(page).to have_css(%(button[aria-label="Delete shared"][form="task-row-delete"][formaction="#{task_path(task)}"]))
      expect(page).to have_css(%(form#task-row-patch[method="post"] input[name="_method"][value="patch"]), visible: :all)
      expect(page).to have_css(%(form#task-row-delete[method="post"] input[name="_method"][value="delete"]), visible: :all)
    end

    it "shows a schedule-tomorrow button on every task" do
      Task.create!(title: "buy milk")
      get tasks_path
      expect(response.body).to include("aria-label=\"Schedule buy milk for tomorrow\"")
      expect(response.body).to include("title=\"Schedule tomorrow\"")
    end

    it "shows a schedule-next-week button on every task, after the schedule-tomorrow button" do
      Task.create!(title: "buy milk")
      get tasks_path
      expect(response.body).to include("aria-label=\"Schedule buy milk for next week\"")
      expect(response.body).to include("title=\"Schedule next week\"")
      tomorrow_index = response.body.index("title=\"Schedule tomorrow\"")
      next_week_index = response.body.index("title=\"Schedule next week\"")
      expect(next_week_index).to be > tomorrow_index
    end
  end

  describe "GET /tasks/new" do
    it "renders the form" do
      get new_task_path
      expect(response).to have_http_status(:ok)
    end

    it "has a notes text box" do
      get new_task_path
      expect(response.parsed_body.at_css("textarea[name='task[notes]']")).to be_present
    end

    it "carries return_to through as a hidden field when present" do
      get new_task_path(return_to: today_tasks_path)
      expect(response.body).to include(%(value="#{today_tasks_path}"))
    end

    it "does not prefill the date field (quick-add owns the date)" do
      travel_to(Time.zone.local(2026, 2, 20, 12, 0, 0)) do
        get new_task_path
        expect(response.body).not_to include(%(value="2026-02-20"))
      end
    end

    it "renders no structured date, project, or priority controls on create" do
      get new_task_path
      expect(response.body).not_to include('name="task[due_date]"')
      expect(response.body).not_to include('name="task[due_time]"')
      expect(response.body).not_to include('name="task[project_id]"')
      expect(response.body).not_to include('name="task[priority]"')
    end
  end

  describe "GET /tasks/:id/edit" do
    it "pre-fills title, notes, due_date, due_time" do
      due = Time.zone.local(2030, 3, 4, 9, 30)
      task = Task.create!(title: "edit me", notes: "some notes", due_at: due)
      get edit_task_path(task)
      expect(response.body).to include("edit me")
      expect(response.body).to include("some notes")
      expect(response.body).to include(due.strftime("%Y-%m-%d"))
      expect(response.body).to include(due.strftime("%H:%M"))
    end

    it "has a control to clear the due time and revert a timed task to all-day" do
      due = Time.zone.local(2030, 3, 4, 9, 30)
      task = Task.create!(title: "edit me", due_at: due)
      get edit_task_path(task)
      expect(Capybara.string(response.body)).to have_button("Clear time")
    end

    it "renders a freeform Reschedule to field" do
      task = Task.create!(title: "edit me")
      get edit_task_path(task)
      expect(response.body).to include('name="reschedule_to"')
    end

    it "pairs project+priority on one row and due date+due time on another" do
      task = Task.create!(title: "edit me")
      get edit_task_path(task)
      doc = Nokogiri::HTML(response.body)

      project_row = doc.at_css("#task_project_id").ancestors(".columns").first
      priority_row = doc.at_css("#task_priority").ancestors(".columns").first
      expect(project_row).not_to be_nil
      expect(project_row).to eq(priority_row)

      due_date_row = doc.at_css("#task_due_date").ancestors(".columns").first
      due_time_row = doc.at_css("#task_due_time").ancestors(".columns").first
      expect(due_date_row).not_to be_nil
      expect(due_date_row).to eq(due_time_row)
    end
  end

  describe "edit link carries return_to back to the originating view" do
    it "Today's edit link points at /tasks/:id/edit?return_to=/tasks/today" do
      Task.create!(title: "edit me")
      get today_tasks_path
      expect(response.body).to match(%r{/tasks/\d+/edit\?return_to=%2Ftasks%2Ftoday})
    end
  end

  describe "Cancel link on the edit form" do
    def cancel_href(body)
      Nokogiri::HTML(body).at_xpath("//a[text()='Cancel']")["href"]
    end

    it "points back to return_to when present" do
      task = Task.create!(title: "t")
      get edit_task_path(task, return_to: today_tasks_path)
      expect(cancel_href(response.body)).to eq(today_tasks_path)
    end

    it "ignores a protocol-relative return_to and falls back to task_list_path" do
      task = Task.create!(title: "t")
      get edit_task_path(task, return_to: "//evil.com")
      expect(cancel_href(response.body)).to eq(tasks_path)
    end

    it "falls back to task_list_path when return_to is absent" do
      task = Task.create!(title: "t")
      get edit_task_path(task)
      expect(cancel_href(response.body)).to eq(tasks_path)
    end
  end

  describe "a request for a missing task" do
    it "returns 404 on edit" do
      get edit_task_path(id: 0)
      expect(response).to have_http_status(:not_found)
    end

    it "returns 404 on complete" do
      patch complete_task_path(id: 0)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /tasks" do
    it "creates a task from the quick-add field, keeping notes as typed" do
      expect {
        post tasks_path, params: { task: { title: "new", notes: "p1 tomorrow #Work" } }
      }.to change(Task, :count).by(1)
      expect(response).to redirect_to(today_tasks_path)
      expect(Task.last.notes).to eq("p1 tomorrow #Work")
      expect(Task.last.priority).to eq(0)
      expect(Task.last.due_at).to be_nil
    end

    it "keeps typed notes when the form re-renders on error" do
      post tasks_path, params: { task: { title: "", notes: "keep me" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.at_css("textarea[name='task[notes]']").text.strip).to eq("keep me")
    end

    it "parses priority from quick-add text" do
      post tasks_path, params: { task: { title: "call p2 dentist" } }
      expect(Task.last.priority).to eq(2)
      expect(Task.last.title).to eq("call dentist")
    end

    describe "creation flash notice" do
      def notice_text = response.parsed_body.at_css(".notification").text

      it "links the title to the new task's edit page" do
        post tasks_path, params: { task: { title: "buy milk" } }
        follow_redirect!
        link = response.parsed_body.at_css(".notification a")
        expect(link.text).to eq("buy milk")
        expect(link["href"]).to eq(edit_task_path(Task.last))
      end

      it "escapes markup in the linked title" do
        post tasks_path, params: { task: { title: "<script>x</script> milk" } }
        follow_redirect!
        expect(response.parsed_body.at_css(".notification script")).to be_nil
        expect(notice_text).to include("“<script>x</script> milk” added.")
      end

      it "flashes just the title for an undated task" do
        post tasks_path, params: { task: { title: "buy milk" } }
        follow_redirect!
        expect(notice_text).to include("“buy milk” added.")
        expect(notice_text).not_to include("Due")
      end

      it "says 'today' for a same-day due date, however it was entered" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          post tasks_path, params: { task: { title: "call dentist 8/15/2026" } }
          follow_redirect!
          expect(notice_text).to include("“call dentist” added. Due today.")
        end
      end

      it "says 'tomorrow' for a next-day due date, however it was entered" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          post tasks_path, params: { task: { title: "call dentist 8/16/2026" } }
          follow_redirect!
          expect(notice_text).to include("“call dentist” added. Due tomorrow.")
        end
      end

      it "adds the time of day for a timed due-today task" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          post tasks_path, params: { task: { title: "call dentist 3pm" } }
          follow_redirect!
          expect(notice_text).to include("“call dentist” added. Due today at 3:00 PM.")
        end
      end

      it "falls back to the absolute date beyond today/tomorrow" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          post tasks_path, params: { task: { title: "call dentist 8/20/2026" } }
          follow_redirect!
          expect(notice_text).to include("“call dentist” added. Due Aug 20.")
        end
      end

      it "flashes the first occurrence's day for a bootstrapped recurring task" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          post tasks_path, params: { task: { title: "water plants every day" } }
          follow_redirect!
          expect(notice_text).to include("“water plants” added. Due today.")
        end
      end
    end

    it "sets due_at from a quick-add date token" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        post tasks_path, params: { task: { title: "Call dentist tomorrow" } }
        task = Task.last
        expect(task.title).to eq("Call dentist")
        expect(task.due_at).to eq(Time.zone.local(2026, 8, 16).beginning_of_day)
        expect(task.all_day?).to eq(true)
      end
    end

    it "persists recurrence from a quick-add phrase" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        post tasks_path, params: { task: { title: "water plants every 3 days" } }
        task = Task.last
        expect(task.title).to eq("water plants")
        expect(task.recurrence).to eq("every 3 days")
        expect(task.due_at).to eq(Time.zone.local(2026, 8, 15).beginning_of_day)
        expect(task.all_day?).to eq(true)
      end
    end

    it "bootstraps a bare weekday recurrence to the first matching weekday on or after today" do
      # Tue Sep 1 -> first Monday is Sep 7, not today.
      travel_to(Time.zone.local(2026, 9, 1, 10, 0, 0)) do
        post tasks_path, params: { task: { title: "team sync every monday" } }
        expect(Task.last.due_at).to eq(Time.zone.local(2026, 9, 7).beginning_of_day)
      end
    end

    describe "'starting' suffix" do
      it "rolls a relative-offset anchor to the first rule occurrence on or after it" do
        travel_to(Time.zone.local(2026, 9, 1, 10, 0, 0)) do
          post tasks_path, params: { task: { title: "do a thing every wednesday starting in 2 days" } }
          task = Task.last
          expect(task.title).to eq("do a thing")
          expect(task.recurrence).to eq("every wednesday")
          # anchor Sep 3 (Thu) -> first Wednesday on/after = Sep 9
          expect(task.due_at).to eq(Time.zone.local(2026, 9, 9).beginning_of_day)
        end
      end

      it "rolls a bare-date anchor" do
        travel_to(Time.zone.local(2026, 9, 1, 10, 0, 0)) do
          post tasks_path, params: { task: { title: "pay dues every monday starting feb 20" } }
          # Chronic -> 2027-02-20 (Sat) -> first Monday on/after = 2027-02-22
          expect(Task.last.due_at).to eq(Time.zone.local(2027, 2, 22).beginning_of_day)
        end
      end

      it "handles a weekday-word anchor with count on the rule" do
        travel_to(Time.zone.local(2026, 9, 1, 10, 0, 0)) do
          post tasks_path, params: { task: { title: "review every 3 thursdays, starting on wed" } }
          task = Task.last
          expect(task.recurrence).to eq("every 3 thursdays")
          # anchor next Wed = Sep 2 -> first Thursday on/after = Sep 3 (count not applied)
          expect(task.due_at).to eq(Time.zone.local(2026, 9, 3).beginning_of_day)
        end
      end

      it "422s a recurring quick-add with a bare date and no 'starting'" do
        expect {
          post tasks_path, params: { task: { title: "clean desk every monday in 3 days" } }
        }.not_to change(Task, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("use &#39;starting&#39; to set when a recurring task begins")
        expect(response.body).to include('value="clean desk every monday in 3 days"')
      end

      it "422s when the starting anchor cannot be read" do
        expect {
          post tasks_path, params: { task: { title: "call vet every monday starting florb" } }
        }.not_to change(Task, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("couldn&#39;t read the starting date")
      end
    end

    describe "'ending after N times' clause" do
      it "stores the count of completions left" do
        post tasks_path, params: { task: { title: "stretch every day ending after 3 times" } }
        task = Task.last
        expect(task).to have_attributes(title: "stretch", recurrence: "every day", recurrence_remaining: 3)
      end

      it "422s a count below 1 and keeps the typed title" do
        expect {
          post tasks_path, params: { task: { title: "stretch every day ending after 0 times" } }
        }.not_to change(Task, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("end count must be at least 1")
        expect(response.body).to include('value="stretch every day ending after 0 times"')
      end

      it "422s, not 500s, a count past the cap" do
        expect {
          post tasks_path, params: { task: { title: "stretch every day ending after 100000000000000000000 times" } }
        }.not_to change(Task, :count)
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    describe "'ending on <date>' clause" do
      around { |example| travel_to(Time.zone.local(2026, 9, 1, 10, 0, 0)) { example.run } }

      def creates_nothing_with(title, message)
        expect { post tasks_path, params: { task: { title: title } } }.not_to change(Task, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include(ERB::Util.html_escape(message))
      end

      it "stores the end at the close of the day" do
        post tasks_path, params: { task: { title: "stretch every day ending on dec 31" } }
        expect(Task.last).to have_attributes(title: "stretch", recurrence_ends_at: Time.zone.local(2026, 12, 31).end_of_day.change(usec: 0))
      end

      it "422s an end before the first occurrence" do
        creates_nothing_with("gym every monday starting feb 20 ending dec 31", "the task ends before its next occurrence")
      end

      it "422s both an end date and a count" do
        creates_nothing_with("stretch every day ending on dec 31 ending after 3 times", "use one ending: a date or a count")
      end

      it "422s an end it cannot read" do
        creates_nothing_with("stretch every day ending on florb", "couldn't read the ending date")
      end
    end

    it "defaults a recurring task with no time to a real time anchor for sub-day recurrence" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        post tasks_path, params: { task: { title: "water plants every 10 minutes" } }
        task = Task.last
        expect(task.recurrence).to eq("every 10 minutes")
        expect(task.all_day?).to eq(false)
        expect(task.due_at).to eq(Time.zone.local(2026, 8, 15, 10, 0, 0))
      end
    end

    it "re-renders 422 on blank title, creating nothing" do
      expect {
        post tasks_path, params: { task: { title: "" } }
      }.not_to change(Task, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end

    it "preserves the raw quick-add phrase and only the recurrence error on failure" do
      # "every 0 days" parses as a recurrence string but fails Recurrence
      # validation; the title field must keep the user's exact phrase and the
      # restored input must not show a stale blank-title error.
      post tasks_path, params: { task: { title: "water plants every 0 days" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('value="water plants every 0 days"')
      expect(response.body).to include("Recurrence is invalid")
      expect(response.body).not_to include("Title can't be blank")
    end

    it "ignores posted structured fields on create (quick-add owns them)" do
      project = Project.create!(name: "Work")
      post tasks_path, params: {
        task: { title: "t", due_date: "2026-02-20", due_time: "14:30", project_id: project.id, priority: 3 }
      }
      task = Task.last
      expect(task.due_at).to be_nil
      expect(task.project_id).to be_nil
      expect(task.priority).to eq(0)
    end

    it "shows a visible title error when a recurrence-only quick-add has no task text" do
      post tasks_path, params: { task: { title: "Every Wednesday." } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('value="Every Wednesday."')
      expect(response.body).to include("Title can&#39;t be blank")
    end

    it "redirects to today" do
      post tasks_path, params: { task: { title: "t" } }
      expect(response).to redirect_to(today_tasks_path)
    end

    it "redirects to today even when return_to names another view" do
      post tasks_path, params: { task: { title: "t" }, return_to: overdue_tasks_path }
      expect(response).to redirect_to(today_tasks_path)
    end

    it "redirects to today for a task added to a project" do
      Project.create!(name: "Work")
      post tasks_path, params: { task: { title: "Call #Work dentist" } }
      expect(response).to redirect_to(today_tasks_path)
    end

    it "redirects to today for a task with a future due date" do
      post tasks_path, params: { task: { title: "Call dentist next month" } }
      expect(response).to redirect_to(today_tasks_path)
    end
  end

  describe "PATCH /tasks/:id" do
    describe "ends on" do
      let(:task) { Task.create!(title: "stretch", recurrence: "every day", due_date: "2030-03-04") }

      it "pre-fills the Ends on date and time fields" do
        task.update!(recurrence_ends_at: Time.zone.local(2030, 3, 9, 17, 0))
        get edit_task_path(task)
        body = response.parsed_body
        expect(body.at_css("input[name='task[ends_on_date]']")["value"]).to eq("2030-03-09")
        expect(body.at_css("input[name='task[ends_on_time]']")["value"]).to eq("17:00")
      end

      it "sets an end from a date alone, and removes it when blank" do
        patch task_path(task), params: { task: { ends_on_date: "2030-03-09", ends_on_time: "" } }
        expect(task.reload.recurrence_ends_at).to eq(Time.zone.local(2030, 3, 9).end_of_day.change(usec: 0))
        patch task_path(task), params: { task: { ends_on_date: "", ends_on_time: "" } }
        expect(task.reload.recurrence_ends_at).to be_nil
      end

      it "shows the end date on the task row" do
        task.update!(recurrence_ends_at: Time.zone.local(2030, 3, 9).end_of_day.change(usec: 0))
        get tasks_path
        expect(response.parsed_body.at_css(".tag:contains('every day')").text).to include("ends Mar 9, 2030")
      end

      it "shows the end time on the task row when the end is timed" do
        task.update!(recurrence_ends_at: Time.zone.local(2030, 3, 9, 17, 0))
        get tasks_path
        expect(response.parsed_body.at_css(".tag:contains('every day')").text).to include("ends Mar 9, 2030, 5:00 PM")
      end

      it "says the series is over when a skip ends it" do
        task.update!(recurrence_ends_at: Time.zone.local(2030, 3, 4).end_of_day.change(usec: 0))
        patch skip_task_path(task)
        expect(flash[:notice]).to include("That was the last one")
        expect(flash[:notice]).not_to include("Next")
      end
    end

    describe "times left" do
      let(:task) { Task.create!(title: "stretch", recurrence: "every day", due_date: "2030-03-04", recurrence_remaining: 5) }

      it "pre-fills the Times left field on the edit form" do
        get edit_task_path(task)
        field = response.parsed_body.at_css("input[name='task[recurrence_remaining]']")
        expect(field.to_h).to include("type" => "number", "min" => "1", "value" => "5")
      end

      it "sets a new count" do
        patch task_path(task), params: { task: { recurrence_remaining: "2" } }
        expect(task.reload.recurrence_remaining).to eq(2)
      end

      it "removes the limit when the field is blank" do
        patch task_path(task), params: { task: { recurrence_remaining: "" } }
        expect(task.reload.recurrence_remaining).to be_nil
      end

      it "422s a count below 1" do
        patch task_path(task), params: { task: { recurrence_remaining: "0" } }
        expect(response).to have_http_status(:unprocessable_content)
        expect(task.reload.recurrence_remaining).to eq(5)
      end

      it "counts down across completions and ends the series on the last one" do
        task.update!(recurrence_remaining: 2)
        patch complete_task_path(task)
        expect(task.reload.recurrence_remaining).to eq(1)
        expect {
          patch complete_task_path(task)
        }.to change(CompletedOccurrence, :count).by(1).and change(Task, :count).by(-1)
      end

      it "422s a non-numeric count" do
        patch task_path(task), params: { task: { recurrence_remaining: "abc" } }
        expect(response).to have_http_status(:unprocessable_content)
        expect(task.reload.recurrence_remaining).to eq(5)
      end

      it "accepts the cap and rejects one past it" do
        patch task_path(task), params: { task: { recurrence_remaining: "10000" } }
        expect(task.reload.recurrence_remaining).to eq(10_000)
        patch task_path(task), params: { task: { recurrence_remaining: "10001" } }
        expect(response).to have_http_status(:unprocessable_content)
      end

      it "422s, not 500s, a count past the cap" do
        patch task_path(task), params: { task: { recurrence_remaining: "100000000000000000000" } }
        expect(response).to have_http_status(:unprocessable_content)
        expect(task.reload.recurrence_remaining).to eq(5)
      end

      it "shows the count on the task row" do
        task
        get tasks_path
        expect(response.parsed_body.at_css(".tag:contains('every day')").text).to include("5 left")
      end

      it "shows no count on a recurring task without a limit" do
        Task.create!(title: "water", recurrence: "every week", due_date: "2030-03-04")
        get tasks_path
        expect(response.parsed_body.at_css(".tag:contains('every week')").text).not_to include("left")
      end
    end

    it "updates on valid params" do
      task = Task.create!(title: "old")
      patch task_path(task), params: { task: { title: "new" } }
      expect(task.reload.title).to eq("new")
    end

    it "re-renders 422 on invalid params, changing nothing" do
      task = Task.create!(title: "old")
      patch task_path(task), params: { task: { title: "" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(task.reload.title).to eq("old")
    end

    it "redirects back to Today when return_to param present" do
      task = Task.create!(title: "old")
      patch task_path(task), params: { task: { title: "new" }, return_to: today_tasks_path }
      expect(response).to redirect_to(today_tasks_path)
    end

    it "redirects back to Upcoming when return_to param present" do
      task = Task.create!(title: "old")
      patch task_path(task), params: { task: { title: "new" }, return_to: upcoming_tasks_path }
      expect(response).to redirect_to(upcoming_tasks_path)
    end

    it "ignores a protocol-relative return_to and falls back to task_list_path" do
      task = Task.create!(title: "old")
      patch task_path(task), params: { task: { title: "new" }, return_to: "//evil.com" }
      expect(response).to redirect_to(tasks_path)
    end

    it "sets and clears recurrence via the edit form" do
      task = Task.create!(title: "old")
      patch task_path(task), params: { task: { recurrence: "every 3 days" } }
      expect(task.reload.recurrence).to eq("every 3 days")

      patch task_path(task), params: { task: { recurrence: "" } }
      expect(task.reload.recurrence).to be_nil
    end

    it "re-renders 422 on an invalid recurrence, changing nothing" do
      task = Task.create!(title: "old")
      patch task_path(task), params: { task: { recurrence: "every potatoes" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(task.reload.recurrence).to be_nil
    end

    describe "a time typed in the recurrence field" do
      let(:task) { Task.create!(title: "standup", recurrence: "every workday", due_date: "2030-03-04") }

      [ "every workday at 4pm", "every workday 16:00", "Every Workday At 4PM" ].each do |typed|
        it "moves the time in #{typed.inspect} to the due time" do
          patch task_path(task), params: { task: { recurrence: typed, due_date: "2030-03-04", due_time: "" } }
          task.reload
          expect([ task.recurrence, task.due_at, task.all_day ])
            .to eq([ "every workday", Time.zone.local(2030, 3, 4, 16, 0), false ])
        end
      end

      # The Due time field posts pre-filled, so the recurrence text is the newer intent.
      it "wins over the due time field" do
        patch task_path(task), params: { task: { recurrence: "every workday at 4pm", due_date: "2030-03-04", due_time: "09:00" } }
        expect(task.reload.due_at).to eq(Time.zone.local(2030, 3, 4, 16, 0))
      end

      it "stays invalid when the text holds more than a rule and a time" do
        patch task_path(task), params: { task: { recurrence: "every day 4pm p1" } }
        expect(response).to have_http_status(:unprocessable_content)
        expect(task.reload.recurrence).to eq("every workday")
      end

      it "leaves the due time to the reschedule box when rescheduling" do
        patch task_path(task), params: { task: { recurrence: "every workday at 4pm" }, reschedule_to: "3/5/2030 9am" }
        task.reload
        expect([ task.recurrence, task.due_at ]).to eq([ "every workday", Time.zone.local(2030, 3, 5, 9, 0) ])
      end
    end

    it "bootstraps a weekday recurrence set via edit to the next matching weekday" do
      travel_to(Time.zone.local(2026, 9, 1, 10, 0, 0)) do # Tuesday
        task = Task.create!(title: "sync")
        patch task_path(task), params: { task: { recurrence: "every monday" } }
        expect(task.reload.due_at).to eq(Time.zone.local(2026, 9, 7).beginning_of_day)
      end
    end

    it "anchors a sub-day recurrence set via edit on a dateless task" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        task = Task.create!(title: "pills")
        patch task_path(task), params: { task: { recurrence: "every 10 minutes" } }
        task.reload
        expect(task.recurrence).to eq("every 10 minutes")
        expect(task.all_day?).to eq(false)
        expect(task.due_at).to eq(Time.zone.local(2026, 8, 15, 10, 0, 0))
      end
    end

    it "anchors a sub-day recurrence when the form posts blank due date and time" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        task = Task.create!(title: "pills")
        patch task_path(task), params: { task: { recurrence: "every 10 minutes", due_date: "", due_time: "" } }
        task.reload
        expect(task.recurrence).to eq("every 10 minutes")
        expect(task.all_day?).to eq(false)
        expect(task.due_at).to eq(Time.zone.local(2026, 8, 15, 10, 0, 0))
      end
    end

    it "re-anchors a sub-day recurrence set via edit on an all-day task" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        task = Task.create!(title: "pills", due_date: "2026-08-20")
        patch task_path(task), params: {
          task: { recurrence: "every 10 minutes", due_date: "2026-08-20", due_time: "" }
        }
        task.reload
        expect(task.all_day?).to eq(false)
        expect(task.due_at).to eq(Time.zone.local(2026, 8, 20, 10, 0, 0))
      end
    end

    it "honors an explicit blank due_date to clear a dated recurring task's anchor" do
      task = Task.create!(title: "pills", recurrence: "every 3 days", due_date: "2026-08-20")
      patch task_path(task), params: { task: { recurrence: "every 3 days", due_date: "", due_time: "" } }
      task.reload
      expect(task.due_at).to be_nil
      expect(task.all_day?).to eq(false)
      expect(task.recurrence).to eq("every 3 days")
    end

    it "does not seed a timed anchor from invalid sub-day recurrence on update" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        task = Task.create!(title: "pills")
        patch task_path(task), params: {
          task: { recurrence: "every 0 minutes", due_date: "", due_time: "" }
        }
        expect(response).to have_http_status(:unprocessable_content)

        # Fixing the recurrence without touching the date/time fields must not
        # leave behind a seeded anchor from the failed request.
        patch task_path(task), params: { task: { recurrence: "every 10 minutes", due_date: "", due_time: "" } }
        task.reload
        expect(task.recurrence).to eq("every 10 minutes")
        expect(task.all_day?).to eq(false)
        expect(task.due_at).to eq(Time.zone.local(2026, 8, 15, 10, 0, 0))
      end
    end

    it "does not re-add today when a cleared recurring task is edited again" do
      task = Task.create!(title: "pills", recurrence: "every 3 days", due_date: "2026-08-20")
      travel_to(Time.zone.local(2026, 9, 1, 10, 0, 0)) do
        patch task_path(task), params: { task: { recurrence: "every 3 days", due_date: "", due_time: "" } }
        patch task_path(task), params: { task: { title: "pills", recurrence: "every 3 days", due_date: "", due_time: "" } }
      end

      task.reload
      expect(task.due_at).to be_nil
    end

    it "falls back to task_list_path with no referer" do
      task = Task.create!(title: "old")
      patch task_path(task), params: { task: { title: "new" } }
      expect(response).to redirect_to(tasks_path)
    end

    describe "in-progress toggle" do
      it "sets and clears the flag, returning to the originating view" do
        task = Task.create!(title: "t", due_at: Time.current)
        patch task_path(task), params: { task: { in_progress: "true" }, return_to: today_tasks_path }
        expect(response).to redirect_to(today_tasks_path)
        expect(task.reload.in_progress).to be(true)

        patch task_path(task), params: { task: { in_progress: "false" }, return_to: today_tasks_path }
        expect(task.reload.in_progress).to be(false)
      end
    end

    describe "schedule-tomorrow button" do
      it "reschedules the task to tomorrow, carrying the task's current picker values as the button does" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          task = Task.create!(title: "t", due_date: "2026-08-20")
          patch task_path(task), params: {
            task: { due_date: task.due_date, due_time: task.due_time },
            reschedule_to: "tomorrow"
          }
          expect(response).to redirect_to(tasks_path)
          expect(task.reload.due_at).to eq(Time.zone.local(2026, 8, 16).beginning_of_day)
        end
      end
    end

    describe "schedule-next-week button" do
      it "reschedules the task to next week, carrying the task's current picker values as the button does" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          task = Task.create!(title: "t", due_date: "2026-08-20")
          patch task_path(task), params: {
            task: { due_date: task.due_date, due_time: task.due_time },
            reschedule_to: "next week"
          }
          expect(response).to redirect_to(tasks_path)
          expect(task.reload.due_at).to eq(Time.zone.local(2026, 8, 22).beginning_of_day)
        end
      end
    end

    describe "reschedule flash notice" do
      it "says 'tomorrow' when the schedule-tomorrow button is used" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          task = Task.create!(title: "call dentist", due_date: "2026-08-20")
          patch task_path(task), params: {
            task: { due_date: task.due_date, due_time: task.due_time },
            reschedule_to: "tomorrow"
          }
          follow_redirect!
          expect(response.body).to include("“call dentist” rescheduled. Due tomorrow.")
        end
      end

      it "falls back to the absolute date when the schedule-next-week button is used" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          task = Task.create!(title: "call dentist", due_date: "2026-08-20")
          patch task_path(task), params: {
            task: { due_date: task.due_date, due_time: task.due_time },
            reschedule_to: "next week"
          }
          follow_redirect!
          expect(response.body).to include("“call dentist” rescheduled. Due Aug 22.")
        end
      end

      it "adds the time of day for a timed reschedule" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          task = Task.create!(title: "call dentist", due_date: "2026-08-20")
          patch task_path(task), params: {
            task: { due_date: task.due_date, due_time: task.due_time },
            reschedule_to: "tomorrow 3pm"
          }
          follow_redirect!
          expect(response.body).to include("“call dentist” rescheduled. Due tomorrow at 3:00 PM.")
        end
      end

      it "does not flash a reschedule notice for a plain edit-form save" do
        task = Task.create!(title: "call dentist", due_date: "2026-08-20")
        patch task_path(task), params: { task: { title: "call dentist", due_date: "2026-08-21", due_time: "" } }
        follow_redirect!
        expect(response.body).not_to include("rescheduled")
      end
    end

    describe "reschedule_to freeform field" do
      it "sets a date on an undated task from a relative phrase" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          task = Task.create!(title: "t")
          patch task_path(task), params: { task: { title: "t", due_date: "", due_time: "" }, reschedule_to: "tomorrow" }
          expect(response).to redirect_to(tasks_path)
          task.reload
          expect(task.due_at).to eq(Time.zone.local(2026, 8, 16).beginning_of_day)
          expect(task.all_day?).to eq(true)
        end
      end

      it "sets a date from a weekday phrase" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          task = Task.create!(title: "t")
          patch task_path(task), params: { task: { title: "t", due_date: "", due_time: "" }, reschedule_to: "next wednesday" }
          due = task.reload.due_at
          expect(due.wednesday?).to eq(true)
          expect(due.to_date).to be > Date.new(2026, 8, 15)
        end
      end

      it "sets date and time from a phrase with a time token" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          task = Task.create!(title: "t")
          patch task_path(task), params: { task: { title: "t", due_date: "", due_time: "" }, reschedule_to: "tomorrow 3pm" }
          task.reload
          expect(task.due_at).to eq(Time.zone.local(2026, 8, 16, 15, 0, 0))
          expect(task.all_day?).to eq(false)
        end
      end

      it "handles an 'in N unit' offset" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          task = Task.create!(title: "t")
          patch task_path(task), params: { task: { title: "t", due_date: "", due_time: "" }, reschedule_to: "in 2 months" }
          expect(task.reload.due_at.to_date).to eq(Date.new(2026, 10, 15))
        end
      end

      it "sets a date from a numeric slash phrase (US-ordered MM/DD/YYYY)" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          task = Task.create!(title: "t")
          patch task_path(task), params: { task: { title: "t", due_date: "", due_time: "" }, reschedule_to: "9/15/2027" }
          expect(task.reload.due_at.to_date).to eq(Date.new(2027, 9, 15))
        end
      end

      it "sets a date from a numeric dash phrase (US-ordered MM-DD-YYYY)" do
        travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
          task = Task.create!(title: "t")
          patch task_path(task), params: { task: { title: "t", due_date: "", due_time: "" }, reschedule_to: "9-15-2027" }
          expect(task.reload.due_at.to_date).to eq(Date.new(2027, 9, 15))
        end
      end

      it "removes the time when the phrase is date-only, keeping the pickers unchanged" do
        task = Task.create!(title: "t", due_at: Time.zone.local(2026, 2, 20, 9, 15))
        travel_to(Time.zone.local(2026, 2, 10, 12, 0, 0)) do
          patch task_path(task), params: {
            task: { title: "t", due_date: "2026-02-20", due_time: "09:15" },
            reschedule_to: "tomorrow"
          }
        end
        task.reload
        expect(task.all_day?).to eq(true)
        expect(task.due_at).to eq(Time.zone.local(2026, 2, 11).beginning_of_day)
      end

      it "moves a recurring task's next occurrence only, stashing the phase anchor" do
        travel_to(Time.zone.local(2026, 8, 17, 10, 0, 0)) do
          task = Task.create!(title: "t", recurrence: "every 3 days",
                              due_at: Time.zone.local(2026, 8, 20).beginning_of_day, all_day: true)
          patch task_path(task), params: {
            task: { title: "t", recurrence: "every 3 days", due_date: "2026-08-20", due_time: "" },
            reschedule_to: "tomorrow 3pm"
          }
          expect(response).to redirect_to(tasks_path)
          task.reload
          expect(task.recurrence).to eq("every 3 days")
          expect(task.due_at).to eq(Time.zone.local(2026, 8, 18, 15, 0, 0))
          expect(task.recurrence_anchor_at).to eq(Time.zone.local(2026, 8, 20).beginning_of_day)
          expect(task.recurrence_anchor_all_day).to eq(true)
        end
      end

      it "keeps the first anchor when the next occurrence is rescheduled twice" do
        travel_to(Time.zone.local(2026, 8, 17, 10, 0, 0)) do
          task = Task.create!(title: "t", recurrence: "every 3 days",
                              due_at: Time.zone.local(2026, 8, 20).beginning_of_day, all_day: true)
          patch task_path(task), params: {
            task: { title: "t", recurrence: "every 3 days", due_date: "2026-08-20", due_time: "" },
            reschedule_to: "tomorrow"
          }
          patch task_path(task), params: {
            task: { title: "t", recurrence: "every 3 days", due_date: task.reload.due_date, due_time: "" },
            reschedule_to: "in 2 days"
          }
          expect(task.reload.recurrence_anchor_at).to eq(Time.zone.local(2026, 8, 20).beginning_of_day)
        end
      end

      it "clears the anchor when the recurrence string is later edited" do
        travel_to(Time.zone.local(2026, 8, 17, 10, 0, 0)) do
          task = Task.create!(title: "t", recurrence: "every 3 days",
                              due_at: Time.zone.local(2026, 8, 20).beginning_of_day, all_day: true)
          patch task_path(task), params: {
            task: { title: "t", recurrence: "every 3 days", due_date: "2026-08-20", due_time: "" },
            reschedule_to: "tomorrow"
          }
          expect(task.reload.recurrence_anchor_at).to be_present
          patch task_path(task), params: {
            task: { title: "t", recurrence: "every 4 days", due_date: task.reload.due_date, due_time: "" }
          }
          expect(task.reload.recurrence_anchor_at).to be_nil
        end
      end

      it "does not touch the anchor on an unrelated edit of a rescheduled recurring task" do
        travel_to(Time.zone.local(2026, 8, 17, 10, 0, 0)) do
          task = Task.create!(title: "t", recurrence: "every 3 days",
                              due_at: Time.zone.local(2026, 8, 20).beginning_of_day, all_day: true)
          patch task_path(task), params: {
            task: { title: "t", recurrence: "every 3 days", due_date: "2026-08-20", due_time: "" },
            reschedule_to: "tomorrow"
          }
          patch task_path(task), params: {
            task: { title: "renamed", recurrence: "every 3 days", due_date: task.reload.due_date, due_time: "" }
          }
          expect(task.reload.recurrence_anchor_at).to be_present
        end
      end

      it "resumes the original schedule after the rescheduled occurrence is completed" do
        travel_to(Time.zone.local(2026, 8, 17, 10, 0, 0)) do
          task = Task.create!(title: "meeting", recurrence: "every monday",
                              due_at: Time.zone.local(2026, 8, 17, 9, 0, 0), all_day: false)
          patch task_path(task), params: {
            task: { title: "meeting", recurrence: "every monday", due_date: "2026-08-17", due_time: "09:00" },
            reschedule_to: "wednesday 3pm"
          }
          expect(task.reload.due_at).to eq(Time.zone.local(2026, 8, 19, 15, 0, 0))
        end
        travel_to(Time.zone.local(2026, 8, 19, 16, 0, 0)) do
          patch complete_task_path(Task.first)
          task = Task.first
          expect(task.due_at).to eq(Time.zone.local(2026, 8, 24, 9, 0, 0))
          expect(task.recurrence_anchor_at).to be_nil
        end
      end

      it "reschedules a rolling recurring task without disturbing its from-completion stepping" do
        travel_to(Time.zone.local(2026, 8, 17, 10, 0, 0)) do
          task = Task.create!(title: "t", recurrence: "every! 2 days",
                              due_at: Time.zone.local(2026, 8, 18, 9, 0, 0), all_day: false)
          patch task_path(task), params: {
            task: { title: "t", recurrence: "every! 2 days", due_date: "2026-08-18", due_time: "09:00" },
            reschedule_to: "in 5 days"
          }
          expect(task.reload.due_at.to_date).to eq(Date.new(2026, 8, 22))
        end
        travel_to(Time.zone.local(2026, 8, 22, 14, 0, 0)) do
          patch complete_task_path(Task.first)
          task = Task.first
          expect(task.due_at).to eq(Time.zone.local(2026, 8, 24, 14, 0, 0))
          expect(task.recurrence_anchor_at).to be_nil
        end
      end

      it "moves only the next occurrence of an every-N-months task" do
        travel_to(Time.zone.local(2026, 8, 10, 10, 0, 0)) do
          task = Task.create!(title: "rent", recurrence: "every 2 months",
                              due_at: Time.zone.local(2026, 9, 1).beginning_of_day, all_day: true)
          patch task_path(task), params: {
            task: { title: "rent", recurrence: "every 2 months", due_date: "2026-09-01", due_time: "" },
            reschedule_to: "in 10 days"
          }
        end
        travel_to(Time.zone.local(2026, 8, 21, 10, 0, 0)) do
          patch complete_task_path(Task.first)
          task = Task.first
          expect(task.due_at).to eq(Time.zone.local(2026, 9, 1).beginning_of_day + 60.days)
          expect(task.all_day?).to eq(true)
        end
      end

      it "clears the anchor when a later edit clears the due date" do
        travel_to(Time.zone.local(2026, 8, 17, 10, 0, 0)) do
          task = Task.create!(title: "t", recurrence: "every 3 days",
                              due_at: Time.zone.local(2026, 8, 20).beginning_of_day, all_day: true)
          patch task_path(task), params: {
            task: { title: "t", recurrence: "every 3 days", due_date: "2026-08-20", due_time: "" },
            reschedule_to: "tomorrow"
          }
          expect(task.reload.recurrence_anchor_at).to be_present
          patch task_path(task), params: {
            task: { title: "t", recurrence: "every 3 days", due_date: "", due_time: "" }
          }
          task.reload
          expect(task.recurrence_anchor_at).to be_nil
          expect(task.recurrence_anchor_all_day).to be_nil
        end
      end

      it "rejects changing the recurrence string in the same submit as a reschedule" do
        task = Task.create!(title: "t", recurrence: "every 3 days",
                            due_at: Time.zone.local(2026, 8, 20).beginning_of_day, all_day: true)
        patch task_path(task), params: {
          task: { title: "t", recurrence: "every 4 days", due_date: "2026-08-20", due_time: "" },
          reschedule_to: "tomorrow"
        }
        expect(response).to have_http_status(:unprocessable_content)
        expect(task.reload.recurrence).to eq("every 3 days")
        expect(task.recurrence_anchor_at).to be_nil
      end

      it "rejects when the date picker was also changed" do
        task = Task.create!(title: "t")
        patch task_path(task), params: {
          task: { title: "t", due_date: "2026-09-01", due_time: "" },
          reschedule_to: "tomorrow"
        }
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("not both")
        expect(task.reload.due_at).to be_nil
      end

      it "rejects when only the time picker was changed" do
        task = Task.create!(title: "t", due_at: Time.zone.local(2026, 8, 20, 9, 0))
        patch task_path(task), params: {
          task: { title: "t", due_date: "2026-08-20", due_time: "11:30" },
          reschedule_to: "tomorrow"
        }
        expect(response).to have_http_status(:unprocessable_content)
        expect(task.reload.due_at).to eq(Time.zone.local(2026, 8, 20, 9, 0))
      end

      it "rejects an unparseable phrase, changing nothing" do
        task = Task.create!(title: "t")
        patch task_path(task), params: {
          task: { title: "t", due_date: "", due_time: "" },
          reschedule_to: "not a date at all"
        }
        expect(response).to have_http_status(:unprocessable_content)
        expect(task.reload.due_at).to be_nil
      end

      it "ignores a blank reschedule_to and updates normally" do
        task = Task.create!(title: "old")
        patch task_path(task), params: { task: { title: "new", due_date: "", due_time: "" }, reschedule_to: "" }
        expect(response).to redirect_to(tasks_path)
        expect(task.reload.title).to eq("new")
      end
    end
  end

  describe "DELETE /tasks/:id" do
    it "removes the task" do
      task = Task.create!(title: "gone")
      expect { delete task_path(task) }.to change(Task, :count).by(-1)
    end

    it "redirects back to Today when referred from Today" do
      task = Task.create!(title: "gone")
      delete task_path(task), headers: { "HTTP_REFERER" => today_tasks_path }
      expect(response).to redirect_to(today_tasks_path)
    end

    it "redirects back to Upcoming when referred from Upcoming" do
      task = Task.create!(title: "gone")
      delete task_path(task), headers: { "HTTP_REFERER" => upcoming_tasks_path }
      expect(response).to redirect_to(upcoming_tasks_path)
    end

    it "falls back to task_list_path with no referer" do
      task = Task.create!(title: "gone")
      delete task_path(task)
      expect(response).to redirect_to(tasks_path)
    end
  end

  describe "complete with notes" do
    it "links each task row to the completion-notes page" do
      task = Task.create!(title: "do it")
      get tasks_path
      link = response.parsed_body.at_css("a[aria-label='Complete do it with notes']")
      expect(link["href"]).to eq(complete_with_notes_task_path(task, return_to: tasks_path))
    end

    it "gives both complete checkboxes hover text" do
      Task.create!(title: "do it")
      get tasks_path
      page = response.parsed_body
      expect(page.at_css("button[aria-label='Complete do it']")["title"]).to eq("Complete")
      expect(page.at_css("a[aria-label='Complete do it with notes']")["title"]).to eq("Complete with notes")
    end

    it "renders a completion-notes form that completes the task" do
      task = Task.create!(title: "do it")
      get complete_with_notes_task_path(task, return_to: today_tasks_path)
      form = response.parsed_body.at_css("form[action='#{complete_task_path(task)}']")
      expect(form.at_css("textarea[name='completion_notes']")).to be_present
      expect(form.at_css("input[name='return_to']")["value"]).to eq(today_tasks_path)
    end

    it "saves the notes on the occurrence and returns to the originating view" do
      task = Task.create!(title: "do it")
      patch complete_task_path(task), params: { completion_notes: "Done early", return_to: today_tasks_path }
      expect(response).to redirect_to(today_tasks_path)
      expect(CompletedOccurrence.last.completion_notes).to eq("Done early")
    end

    it "stores nothing when the notes box is blank" do
      task = Task.create!(title: "do it")
      patch complete_task_path(task), params: { completion_notes: "" }
      expect(CompletedOccurrence.last.completion_notes).to be_nil
    end

    it "returns 404 for a missing task" do
      get complete_with_notes_task_path(id: 0)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "PATCH /tasks/:id/complete" do
    it "completes the task and creates an occurrence" do
      task = Task.create!(title: "do it")
      patch complete_task_path(task)
      expect(response).to redirect_to(tasks_path)
      expect(Task.exists?(task.id)).to be(false)
      expect(CompletedOccurrence.last.task_title).to eq("do it")
    end

    it "drops the task from the active index" do
      task = Task.create!(title: "do it")
      patch complete_task_path(task)
      get tasks_path
      # The completion flash names the task, so check the list, not the whole page.
      expect(Capybara.string(response.body)).to have_no_css("td", text: "do it")
    end

    it "flashes a completion notice naming the task, with no next date for a one-off" do
      task = Task.create!(title: "do it")
      patch complete_task_path(task)
      follow_redirect!
      expect(response.body).to include("“do it” completed.")
      expect(response.body).not_to include("Next:")
    end

    it "shows markup in a completed task's title as literal text" do
      task = Task.create!(title: "<b>do</b> it")
      patch complete_task_path(task)
      follow_redirect!
      expect(response.parsed_body.at_css(".notification").text).to include("“<b>do</b> it” completed.")
    end

    it "flashes the next scheduled date and time when completing a timed recurring task" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        task = Task.create!(title: "water plants", recurrence: "every 3 days",
                            due_at: Time.zone.local(2026, 8, 15, 9, 0))
        patch complete_task_path(task)
        follow_redirect!
        expect(response.body).to include("“water plants” completed. Next: Aug 18, 9:00 AM.")
      end
    end

    it "flashes an all-day next date with no time for an all-day recurring task" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        task = Task.create!(title: "bins", recurrence: "every 3 days", due_date: "2026-08-15")
        patch complete_task_path(task)
        follow_redirect!
        expect(response.body).to include("“bins” completed. Next: Aug 18.")
      end
    end

    it "redirects back to Today when referred from Today" do
      task = Task.create!(title: "do it")
      patch complete_task_path(task), headers: { "HTTP_REFERER" => today_tasks_path }
      expect(response).to redirect_to(today_tasks_path)
    end

    it "redirects back to Upcoming when referred from Upcoming" do
      task = Task.create!(title: "do it")
      patch complete_task_path(task), headers: { "HTTP_REFERER" => upcoming_tasks_path }
      expect(response).to redirect_to(upcoming_tasks_path)
    end

    it "redirects to the task's project list" do
      project = Project.create!(name: "Work")
      task = Task.create!(title: "do it", project: project)
      patch complete_task_path(task)
      expect(response).to redirect_to(project_tasks_path(project))
    end

    it "keeps a recurring task active and out of Completed after completion" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        task = Task.create!(title: "water plants", recurrence: "every 3 days",
                            due_at: Time.zone.local(2026, 8, 15, 9, 0))
        patch complete_task_path(task)
        task.reload
        expect(Task.count).to eq(1)
        expect(task.due_at).to eq(Time.zone.local(2026, 8, 18, 9, 0))
        expect(CompletedOccurrence.last.task_title).to eq("water plants")

        get tasks_path
        expect(response.body).to include("water plants")
      end
    end

    it "falls back to task_list_path with no referer" do
      task = Task.create!(title: "do it")
      patch complete_task_path(task)
      expect(response).to redirect_to(tasks_path)
    end
  end

  describe "PATCH /tasks/:id/skip" do
    it "advances the task's due_at without creating a CompletedOccurrence" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        task = Task.create!(title: "water plants", recurrence: "every 3 days",
                            due_at: Time.zone.local(2026, 8, 15, 9, 0))
        patch skip_task_path(task)
        expect(response).to redirect_to(tasks_path)
        task.reload
        expect(task.due_at).to eq(Time.zone.local(2026, 8, 18, 9, 0))
        expect(CompletedOccurrence.count).to eq(0)
      end
    end

    it "flashes a skip notice naming the task and its next date" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        task = Task.create!(title: "water plants", recurrence: "every 3 days",
                            due_at: Time.zone.local(2026, 8, 15, 9, 0))
        patch skip_task_path(task)
        follow_redirect!
        expect(response.body).to include("“water plants” skipped. Next: Aug 18, 9:00 AM.")
      end
    end

    it "redirects back to Today when referred from Today" do
      task = Task.create!(title: "water plants", recurrence: "every day", due_at: Time.current)
      patch skip_task_path(task), headers: { "HTTP_REFERER" => today_tasks_path }
      expect(response).to redirect_to(today_tasks_path)
    end
  end

  describe "GET /tasks/completed" do
    it "lists completed titles and hides active ones" do
      Task.create!(title: "active-one")
      CompletedOccurrence.create!(task_title: "done-one", priority: 0, completed_at: Time.current)
      get completed_tasks_path
      expect(response.body).to include("done-one")
      expect(response.body).not_to include("active-one")
    end

    it "previews each occurrence's completion notes under its title" do
      CompletedOccurrence.create!(task_title: "done-one", priority: 0, completed_at: Time.current,
                                  completion_notes: "Fixed it\nUsed tape")
      get completed_tasks_path
      expect(response.parsed_body.at_css("td .task-notes").text).to eq("Fixed it...")
    end

    it "renders no preview for an occurrence without completion notes" do
      CompletedOccurrence.create!(task_title: "done-one", priority: 0, completed_at: Time.current, notes: "task note")
      get completed_tasks_path
      expect(response.parsed_body.at_css(".task-notes")).to be_nil
    end

    it "orders most-recently-completed first" do
      CompletedOccurrence.create!(task_title: "older", priority: 0, completed_at: 2.hours.ago)
      CompletedOccurrence.create!(task_title: "newer", priority: 0, completed_at: 1.minute.ago)
      get completed_tasks_path
      expect(response.body.index("newer")).to be < response.body.index("older")
    end

    describe "pagination" do
      before { stub_const("TasksController::COMPLETED_PER_PAGE", 2) }

      # done-1 is the newest, so it lands first on page 1.
      def complete_tasks(count)
        (1..count).each { |i| CompletedOccurrence.create!(task_title: "done-#{i}-", priority: 0, completed_at: i.minutes.ago) }
      end

      def titles = response.parsed_body.css("td s").map(&:text)
      def pager_links = response.parsed_body.css("nav.pagination a").to_h { |a| [ a.text.strip, a["href"] ] }

      it "shows one page of rows at a time, newest first" do
        complete_tasks(5)
        get completed_tasks_path(page: 2)
        expect(titles).to eq([ "done-3-", "done-4-" ])
      end

      it "puts the pager above and below the list, without duplicate ids" do
        complete_tasks(5)
        get completed_tasks_path
        body = response.parsed_body
        expect(body.css("nav.pagination + table, table + nav.pagination").size).to eq(2)
        expect(body.css("nav.pagination input[id]")).to be_empty
      end

      it "hides the pager when everything fits on one page" do
        complete_tasks(2)
        get completed_tasks_path
        expect(response.parsed_body.at_css("nav.pagination")).to be_nil
      end

      it "links Next and Last from page 1, but not First or Previous" do
        complete_tasks(5)
        get completed_tasks_path
        expect(pager_links).to include("Next" => completed_tasks_path(page: 2), "Last" => completed_tasks_path(page: 3))
        expect(pager_links.keys).not_to include("First", "Previous")
      end

      it "links First and Previous from the last page, but not Next or Last" do
        complete_tasks(5)
        get completed_tasks_path(page: 3)
        expect(pager_links).to include("First" => completed_tasks_path(page: 1), "Previous" => completed_tasks_path(page: 2))
        expect(pager_links.keys).not_to include("Next", "Last")
      end

      it "links the pages two either side of the current one and marks the current page" do
        complete_tasks(20)
        get completed_tasks_path(page: 5)
        numbers = response.parsed_body.at_css("nav.pagination").css("ul.pagination-list a").map { |a| a.text.strip }
        expect(numbers).to eq(%w[3 4 5 6 7])
        expect(response.parsed_body.at_css("a[aria-current=page]").text.strip).to eq("5")
      end

      it "clamps a page past the end to the last page" do
        complete_tasks(5)
        get completed_tasks_path(page: 99)
        expect(titles).to eq([ "done-5-" ])
      end

      it "treats a non-numeric page as page 1" do
        complete_tasks(3)
        get completed_tasks_path(page: "abc")
        expect(titles).to eq([ "done-1-", "done-2-" ])
      end

      it "keeps rows with the same completion time on a stable page" do
        at = Time.current
        (1..3).each { |i| CompletedOccurrence.create!(task_title: "tie-#{i}-", priority: 0, completed_at: at) }
        get completed_tasks_path(page: 2)
        expect(titles).to eq([ "tie-1-" ]) # newest id first, so the oldest id is alone on page 2
      end

      it "offers a GET box to jump to a page, bounded by the last page" do
        complete_tasks(5)
        get completed_tasks_path
        form = response.parsed_body.at_css("nav.pagination form")
        expect(form["method"]).to eq("get")
        expect(form["action"]).to eq(completed_tasks_path)
        expect(form.at_css("input[name=page]").to_h).to include("min" => "1", "max" => "3")
        expect(form.at_css("button[type=submit]")).to be_present # phone number pads have no Enter key
      end
    end
  end

  describe "organization: form fields (slice 2)" do
    it "creates an Inbox task when no #project token is present" do
      post tasks_path, params: { task: { title: "t" } }
      expect(Task.last.project_id).to be_nil
    end

    it "associates labels on create" do
      a = Label.create!(name: "a")
      b = Label.create!(name: "b")
      post tasks_path, params: { task: { title: "t", label_ids: [ a.id, b.id ] } }
      expect(Task.last.labels).to contain_exactly(a, b)
    end

    it "clears labels when the checkbox set submits empty" do
      a = Label.create!(name: "a")
      task = Task.create!(title: "t", labels: [ a ])
      patch task_path(task), params: { task: { title: "t", label_ids: [ "" ] } }
      expect(task.reload.labels).to be_empty
    end

    it "changes project, priority, and labels together on update" do
      project = Project.create!(name: "Work")
      label = Label.create!(name: "a")
      task = Task.create!(title: "t")
      patch task_path(task), params: {
        task: { title: "t", project_id: project.id, priority: 2, label_ids: [ label.id ] }
      }
      task.reload
      expect(task.project).to eq(project)
      expect(task.priority).to eq(2)
      expect(task.labels).to contain_exactly(label)
    end

    it "pre-checks current labels on the edit form" do
      label = Label.create!(name: "chosen")
      task = Task.create!(title: "t", labels: [ label ])
      get edit_task_path(task)
      expect(Capybara.string(response.body)).to have_css(
        "input[type=checkbox][name='task[label_ids][]'][value='#{label.id}'][checked]"
      )
    end
  end

  describe "organization: Inbox + per-project views (slice 2)" do
    def helper_tint(project)
      ApplicationController.helpers.project_tint(project)
    end

    it "Inbox shows only nil-project active tasks" do
      project = Project.create!(name: "Work")
      Task.create!(title: "inbox-task")
      Task.create!(title: "work-task", project: project)
      get tasks_path
      expect(response.body).to include("inbox-task")
      expect(response.body).not_to include("work-task")
    end

    it "Inbox shows an overdue nil-project task, marked with the danger background class" do
      Task.create!(title: "overdue-inbox-task", due_at: 1.day.ago)
      get tasks_path
      expect(response.body).to include("overdue-inbox-task")
      expect(Capybara.string(response.body)).to have_css(
        "tr.has-background-danger-light", text: "overdue-inbox-task"
      )
    end

    it "marks a task overdue by over a month with the darkest danger shade" do
      Task.create!(title: "ancient-task", due_at: 2.months.ago)
      get tasks_path
      expect(Capybara.string(response.body)).to have_css(
        "tr.has-background-danger-80", text: "ancient-task"
      )
    end

    it "tints a project task's row with the project colour" do
      project = Project.create!(name: "Work")
      Task.create!(title: "work-task", project: project)
      get project_tasks_path(project)
      row = Capybara.string(response.body).find("tr", text: "work-task")
      expect(row[:style]).to include("background-color: #{helper_tint(project)}")
    end

    it "tints rows by their own project in a mixed-project view" do
      work = Project.create!(name: "Work")
      home = Project.create!(name: "Home")
      Task.create!(title: "work-now", project: work, due_at: 1.hour.from_now)
      Task.create!(title: "home-now", project: home, due_at: 1.hour.from_now)
      get today_tasks_path
      page = Capybara.string(response.body)
      expect(page.find("tr", text: "work-now")[:style]).to include(helper_tint(work))
      expect(page.find("tr", text: "home-now")[:style]).to include(helper_tint(home))
    end

    it "does not tint an Inbox (nil-project) row" do
      Task.create!(title: "inbox-task")
      get tasks_path
      row = Capybara.string(response.body).find("tr", text: "inbox-task")
      expect(row[:style].to_s).not_to include("background-color")
    end

    it "keeps the danger background on an overdue project row, with no project tint" do
      project = Project.create!(name: "Work")
      Task.create!(title: "late-work", project: project, due_at: 1.day.ago)
      get project_tasks_path(project)
      row = Capybara.string(response.body).find("tr", text: "late-work")
      expect(row[:class]).to include("has-background-danger-light")
      expect(row[:style].to_s).not_to include("background-color")
    end

    it "tints the project links in the left nav" do
      project = Project.create!(name: "Work")
      get tasks_path
      link = Capybara.string(response.body).find(".menu-list a", text: "Work")
      expect(link[:style]).to include("background-color: #{helper_tint(project)}")
    end

    it "per-project view shows only that project's active tasks, headed by its name" do
      project = Project.create!(name: "Work")
      other = Project.create!(name: "Home")
      Task.create!(title: "work-task", project: project)
      Task.create!(title: "home-task", project: other)
      Task.create!(title: "inbox-task")
      get project_tasks_path(project)
      expect(response.body).to include("work-task")
      expect(response.body).to include("Work")
      expect(response.body).not_to include("home-task")
      expect(response.body).not_to include("inbox-task")
    end

    it "renders a badge for P1 and none for P0" do
      Task.create!(title: "urgent", priority: 3, due_at: Time.current)
      get tasks_path
      expect(Capybara.string(response.body)).to have_css("span.tag.is-danger", text: "P1")

      Task.delete_all
      Task.create!(title: "plain", priority: 0, due_at: Time.current)
      get tasks_path
      expect(response.body).not_to match(/>P[123]</)
    end

    it "renders each assigned label name on the row" do
      label = Label.create!(name: "errand")
      Task.create!(title: "t", labels: [ label ])
      get tasks_path
      expect(response.body).to include("errand")
    end

    it "redirects to the project list after completing a project task" do
      project = Project.create!(name: "Work")
      task = Task.create!(title: "t", project: project)
      patch complete_task_path(task)
      expect(response).to redirect_to(project_tasks_path(project))
    end

    it "redirects to Inbox after completing an inbox task" do
      task = Task.create!(title: "t")
      patch complete_task_path(task)
      expect(response).to redirect_to(tasks_path)
    end

    it "returns 404 for a missing project view" do
      get project_tasks_path(project_id: 0)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "quick-add project tokens (slice 4c)" do
    it "reuses an existing project on exact match" do
      project = Project.create!(name: "Work")
      post tasks_path, params: { task: { title: "Call #Work dentist" } }
      task = Task.last
      expect(task.project).to eq(project)
      expect(task.title).to eq("Call dentist")
    end

    it "reuses an existing project case-insensitively" do
      Project.create!(name: "Work")
      post tasks_path, params: { task: { title: "Call #work dentist" } }
      expect(Task.last.project.name).to eq("Work")
    end

    it "creates the project directly when no near-miss exists" do
      post tasks_path, params: { task: { title: "Call #Errand dentist" } }
      task = Task.last
      expect(task.project.name).to eq("Errand")
      expect(task.title).to eq("Call dentist")
    end

    it "re-renders with a confirm banner on a near-miss, creating nothing" do
      Project.create!(name: "Work")
      expect {
        post tasks_path, params: { task: { title: "Call #Wrok dentist" } }
      }.not_to change(Task, :count)
      expect(Project.find_by(name: "Wrok")).to be_nil
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Did you mean")
      expect(response.body).to include("#Work")
    end

    it "creates the task in the suggested project when Use existing is submitted" do
      project = Project.create!(name: "Work")
      post tasks_path, params: { task: { title: "Call #Wrok dentist" }, project_name: "Work" }
      task = Task.last
      expect(task.project).to eq(project)
      expect(task.title).to eq("Call dentist")
    end

    it "creates the misspelled project when Create anyway is submitted" do
      Project.create!(name: "Work")
      post tasks_path, params: { task: { title: "Call #Wrok dentist" }, force_create_project: "true" }
      task = Task.last
      expect(task.project.name).to eq("Wrok")
      expect(task.title).to eq("Call dentist")
    end
  end

  describe "GET /tasks/today" do
    it "shows overdue, due-today, and undated tasks; hides due-tomorrow and completed" do
      overdue   = Task.create!(title: "overdue-task", due_at: 1.day.ago)
      due_today = Task.create!(title: "today-task", due_at: Time.current)
      undated   = Task.create!(title: "undated-task")
      tomorrow  = Task.create!(title: "tomorrow-task", due_at: 1.day.from_now)
      completed = Task.create!(title: "completed-task")
      completed.complete!

      get today_tasks_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("overdue-task")
      expect(response.body).to include("today-task")
      expect(response.body).to include("undated-task")
      expect(response.body).not_to include("tomorrow-task")
      expect(response.body).not_to include("completed-task")
    end

    it "shows tasks from any project (no project_id scoping)" do
      project = Project.create!(name: "Work")
      Task.create!(title: "project-today-task", due_at: Time.current, project: project)
      get today_tasks_path
      expect(response.body).to include("project-today-task")
    end
  end

  describe "GET /tasks/upcoming" do
    it "shows a due-tomorrow task; hides undated, due-today, day-8, and overdue tasks" do
      Task.create!(title: "tomorrow-task", due_at: 1.day.from_now)
      Task.create!(title: "undated-task")
      Task.create!(title: "today-task", due_at: Time.current)
      Task.create!(title: "day8-task", due_at: 8.days.from_now)
      Task.create!(title: "overdue-task", due_at: 1.day.ago)

      get upcoming_tasks_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("tomorrow-task")
      expect(response.body).not_to include("undated-task")
      expect(response.body).not_to include("today-task")
      expect(response.body).not_to include("day8-task")
      expect(response.body).not_to include("overdue-task")
    end

    it "groups same-date tasks under one heading, ascending by date" do
      Task.create!(title: "tomorrow-a", due_at: 1.day.from_now)
      Task.create!(title: "tomorrow-b", due_at: 1.day.from_now)
      Task.create!(title: "day3-task", due_at: 3.days.from_now)

      get upcoming_tasks_path
      expect(response.body).to include("tomorrow-a")
      expect(response.body).to include("tomorrow-b")

      tomorrow_index = response.body.index(1.day.from_now.to_date.strftime("%A, %b %-d"))
      day3_index = response.body.index(3.days.from_now.to_date.strftime("%A, %b %-d"))
      expect(tomorrow_index).to be < day3_index
    end
  end

  describe "GET /tasks/search" do
    it "renders only the form, no results table, when q is blank" do
      Task.create!(title: "buy milk")
      get search_tasks_path
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("<table")
    end

    it "points the New task link's return_to at Today, not the search page" do
      get search_tasks_path, params: { q: "milk" }
      link = Capybara.string(response.body).find_link("New task", class: "button")
      expect(link[:href]).to eq(new_task_path(return_to: today_tasks_path))
    end

    it "matches a task title case-insensitively by substring" do
      Task.create!(title: "Buy Milk")
      Task.create!(title: "Walk dog")
      get search_tasks_path, params: { q: "milk" }
      expect(response.body).to include("Buy Milk")
      expect(response.body).not_to include("Walk dog")
    end

    it "excludes completed occurrences by default" do
      task = Task.create!(title: "Buy milk")
      task.complete!
      get search_tasks_path, params: { q: "milk" }
      expect(response.body).not_to include("Buy milk")
    end

    it "includes matching completed occurrences, read-only, when include_completed is checked" do
      task = Task.create!(title: "Buy milk")
      task.complete!
      get search_tasks_path, params: { q: "milk", include_completed: "1" }
      expect(response.body).to include("Buy milk")
      expect(response.body).not_to include("aria-label=\"Complete Buy milk\"")
    end

    it "renders a completed occurrence's title as plain text, not an edit link" do
      Task.create!(title: "old milk").complete!
      get search_tasks_path, params: { q: "milk", include_completed: "1" }
      expect(response.body).to include("old milk")
      expect(Capybara.string(response.body)).to have_no_link("old milk")
    end

    it "treats % and _ in the query as literal characters, not LIKE wildcards" do
      Task.create!(title: "c_t")
      Task.create!(title: "cat")
      get search_tasks_path, params: { q: "c_t" }
      expect(response.body).to include("c_t")
      expect(response.body).not_to include(">cat<")
    end

    it "orders matches like every other list: due_at asc, NULLs last" do
      no_due = Task.create!(title: "search-no-due")
      later  = Task.create!(title: "search-later", due_at: 2.days.from_now)
      sooner = Task.create!(title: "search-sooner", due_at: 1.day.from_now)

      get search_tasks_path, params: { q: "search-" }
      order = [ "search-sooner", "search-later", "search-no-due" ].map { |t| response.body.index(t) }
      expect(order).to eq(order.sort)
    end

    it "the Cancel button links to the Inbox" do
      get search_tasks_path
      expect(Capybara.string(response.body)).to have_link("Cancel", href: root_path)
    end
  end

  describe "GET /tasks/overdue" do
    it "shows only tasks due before today" do
      Task.create!(title: "overdue-task", due_at: 1.day.ago)
      Task.create!(title: "today-task", due_at: Time.current.beginning_of_day, all_day: true)
      Task.create!(title: "undated-task")
      Task.create!(title: "tomorrow-task", due_at: 1.day.from_now)
      completed = Task.create!(title: "completed-task", due_at: 1.day.ago)
      completed.complete!

      get overdue_tasks_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("overdue-task")
      expect(response.body).not_to include("today-task")
      expect(response.body).not_to include("undated-task")
      expect(response.body).not_to include("tomorrow-task")
      expect(response.body).not_to include("completed-task")
    end

    it "marks the overdue row with the danger background class" do
      Task.create!(title: "overdue-task", due_at: 1.day.ago)
      get overdue_tasks_path
      expect(response.body).to include("has-background-danger-light")
    end
  end

  describe "GET /tasks/due_since" do
    it "returns a timed task due in (since, now] with id, title, due_at, and a now field" do
      task = Task.create!(title: "due-now", all_day: false, due_at: 1.minute.ago)

      get due_since_tasks_path, params: { since: 5.minutes.ago.iso8601 }
      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["now"]).to be_present
      expect(body["tasks"]).to eq([ { "id" => task.id, "title" => "due-now", "due_at" => task.due_at.utc.iso8601(6) } ])
    end

    it "excludes an all_day task that is technically due" do
      Task.create!(title: "all-day", all_day: true, due_at: Time.current.beginning_of_day)
      timed = Task.create!(title: "timed", all_day: false, due_at: 1.minute.ago)

      get due_since_tasks_path, params: { since: 1.hour.ago.iso8601 }
      body = JSON.parse(response.body)
      expect(body["tasks"].map { |t| t["title"] }).to eq([ "timed" ])
    end

    it "excludes a task with due_at at or before since (already overdue at load)" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0)) do
        due_at = 5.minutes.ago
        Task.create!(title: "boundary", all_day: false, due_at: due_at)
        in_window = Task.create!(title: "in-window", all_day: false, due_at: 1.minute.ago)

        get due_since_tasks_path, params: { since: due_at.iso8601 }
        body = JSON.parse(response.body)
        expect(body["tasks"].map { |t| t["title"] }).to eq([ "in-window" ])
      end
    end

    it "excludes a task due in the future" do
      Task.create!(title: "future", all_day: false, due_at: 1.hour.from_now)

      get due_since_tasks_path, params: { since: 1.day.ago.iso8601 }
      body = JSON.parse(response.body)
      expect(body["tasks"]).to be_empty
    end

    it "returns 400 for an unparseable since" do
      get due_since_tasks_path, params: { since: "not-a-date" }
      expect(response).to have_http_status(:bad_request)
      expect(JSON.parse(response.body)["error"]).to eq("since must be ISO8601")
    end

    it "serializes now with at least the precision of a returned due_at (no re-toast)" do
      travel_to(Time.zone.local(2026, 8, 15, 10, 0, 0) + 0.25) do
        task = Task.create!(title: "ms-task", all_day: false, due_at: Time.current)

        get due_since_tasks_path, params: { since: (Time.current - 1).iso8601(6) }
        body = JSON.parse(response.body)
        expect(body["tasks"].map { |t| t["title"] }).to eq([ "ms-task" ])
        # The client anchors on response.now; a truncated now below the task's
        # due_at would put the task back in the poll window and re-toast it.
        expect(Time.iso8601(body["now"])).to be >= Time.iso8601(body["tasks"].first["due_at"])
      end
    end
  end
end
