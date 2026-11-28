require "json"
require "minitest/autorun"
require_relative "../app/worksheet_reports/revenue"

class WorksheetReportTest < Minitest::Test
  def setup
    rows = {
      "/worksheets/1" => ["account", 10_000, 1250],
      "/worksheets/2" => ["account", 2345, nil],
      "/worksheets/3" => ["overview", 12_345, 0]
    }
    @client = WorksheetClient.new("https://worksheets.example.test") do |uri|
      type, revenue, average = rows.fetch(uri.path)
      JSON.generate(worksheet_type: type, revenue_cents: revenue, average_revenue_cents: average)
    end
  end

  def test_account_total_excludes_the_overview_that_repeats_it
    assert_equal BigDecimal("123.45"), WorksheetReport.account_total(@client, [1, 2, 3])
  end

  def test_whole_dollar_average_distinguishes_unknown_from_zero
    assert_equal "$13", WorksheetReport.average_label(@client, 1)
    assert_equal "Unavailable", WorksheetReport.average_label(@client, 2)
    assert_equal "$0", WorksheetReport.average_label(@client, 3)
  end
end
