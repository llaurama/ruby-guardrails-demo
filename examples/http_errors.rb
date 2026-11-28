require_relative "worksheet_server"
require_relative "../app/worksheet_reports/dashboard"
require_relative "../app/worksheet_reports/nightly_report"

def account(cents, average = nil)
  [200, JSON.generate(worksheet_type: "account", revenue_cents: cents, average_revenue_cents: average)]
end

WorksheetServer.open do |url, replies|
  client = WorksheetClient.new(url)
  puts "WorksheetClient#fetch"
  cases = {
    "HTTP 200, null average" => account(1000),
    "HTTP 200, zero average" => account(1000, 0),
    "HTTP 404" => [404, ""], "HTTP 503" => [503, ""], "HTTP 401" => [401, ""],
    "HTTP 200, malformed JSON" => [200, "{"], "Read timeout" => :stall
  }
  cases.each do |label, response|
    replies << response
    begin
      sheet = client.fetch(1)
      average = sheet.average_revenue_dollars
      puts "  #{label} -> #{sheet.class}, average #{average.nil? ? 'nil' : format('$%.2f', average)}"
    rescue WorksheetClient::Error => error
      puts "  #{label} -> #{error.class}"
    end
  end

  puts "\nDashboard"
  dashboard = WorksheetReport::Dashboard.new(client)
  morning = Time.utc(2026, 11, 28, 8)
  replies << account(1000, 300)
  puts "  HTTP 200, worksheet 1 -> #{dashboard.average(1, at: morning)}"
  replies << [503, ""]
  puts "  HTTP 503, ten minutes later -> #{dashboard.average(1, at: morning + 600)}"
  replies << [503, ""]
  puts "  HTTP 503, worksheet 2 -> #{dashboard.average(2, at: morning + 600)}"

  puts "\nNightly report"
  queue = []
  report = WorksheetReport::NightlyReport.new(client) { |work| queue << work }
  replies << account(1000)
  report.run([1])
  puts format("  Previous report -> $%.2f", report.published_total)
  replies << account(3000) << [503, ""]
  report.run([1, 2])
  puts format("  Second worksheet returned 503 -> still $%.2f, %d retry queued", report.published_total, queue.size)
  replies << account(4000) << account(500)
  queue.shift.call
  puts format("  Retry fetched both worksheets -> published $%.2f", report.published_total)
end
