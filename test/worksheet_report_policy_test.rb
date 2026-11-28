require "minitest/autorun"
require_relative "../app/worksheet_reports/dashboard"
require_relative "../app/worksheet_reports/nightly_report"

class WorksheetReportPolicyTest < Minitest::Test
  Client = Struct.new(:sheets) do
    def fetch(id)
      sheet = sheets.fetch(id)
      raise sheet if sheet.is_a?(WorksheetClient::Error)
      sheet
    end
  end

  def setup
    @sheets = { 1 => account(10, 0), 2 => account(20) }
    client = Client.new(@sheets)
    @dashboard = WorksheetReport::Dashboard.new(client)
    @queue = []
    @report = WorksheetReport::NightlyReport.new(client) { |work| @queue << work }
  end

  def test_dashboard_keeps_the_value_and_time_for_each_worksheet
    morning = Time.utc(2026, 11, 28, 8)
    fresh = @dashboard.average(1, at: morning)
    assert_equal "$0 as of #{morning}", fresh
    fresh.replace("edited by the caller")
    assert_equal "Unavailable as of #{morning}", @dashboard.average(2, at: morning)

    [1, 2, 3].each { |id| @sheets[id] = WorksheetClient::Unavailable.new }
    later = morning + 600
    assert_equal "$0 as of #{morning} (stale)", @dashboard.average(1, at: later)
    assert_equal "Unavailable as of #{morning} (stale)", @dashboard.average(2, at: later)
    assert_equal "Service unavailable (no cached value)", @dashboard.average(3, at: later)
  end

  def test_dashboard_surfaces_permanent_errors_even_with_a_cached_value
    @dashboard.average(1)
    permanent_errors.each do |error|
      @sheets[1] = error
      assert_raises(error.class) { @dashboard.average(1) }
    end
  end

  def test_nightly_report_keeps_the_previous_total_until_a_full_retry_succeeds
    @report.run([1])
    @sheets[1] = account(30)
    @sheets[2] = WorksheetClient::Unavailable.new
    @report.run([1, 2])
    assert_equal BigDecimal("10"), @report.published_total
    assert_equal 1, @queue.size

    @sheets[1] = account(40)
    @sheets[2] = account(5)
    @queue.shift.call
    assert_equal BigDecimal("45"), @report.published_total
    assert_empty @queue
  end

  def test_a_second_outage_exhausts_the_job_retry
    @report.run([1])
    @sheets[2] = WorksheetClient::Unavailable.new
    @report.run([1, 2])
    assert_raises(WorksheetClient::Unavailable) { @queue.shift.call }
    assert_equal BigDecimal("10"), @report.published_total
    assert_empty @queue
  end

  def test_the_job_leaves_the_report_and_queue_alone_on_permanent_errors
    @report.run([1])
    permanent_errors.each do |error|
      @sheets[2] = error
      assert_raises(error.class) { @report.run([1, 2]) }
      assert_equal BigDecimal("10"), @report.published_total
      assert_empty @queue
    end
  end

  private

  def account(dollars, average = nil)
    WorksheetData.new("account", BigDecimal(dollars), average && BigDecimal(average))
  end

  def permanent_errors
    [WorksheetClient::NotFound.new, WorksheetClient::InvalidPayload.new, WorksheetClient::UnexpectedStatus.new(401)]
  end
end
