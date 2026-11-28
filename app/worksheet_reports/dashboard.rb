require_relative "revenue"

module WorksheetReport
  class Dashboard
    def initialize(client)
      @client = client
      @last_good = {}
    end

    def average(id, at: Time.now)
      label = WorksheetReport.average_label(@client, id)
      fresh = "#{label} as of #{at.getutc}"
      @last_good[id] = fresh.dup
      fresh
    rescue WorksheetClient::Unavailable
      cached = @last_good[id]
      cached ? "#{cached} (stale)" : "Service unavailable (no cached value)"
    end
  end
end
