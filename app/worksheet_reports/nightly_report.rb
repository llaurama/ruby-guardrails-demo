require_relative "revenue"

module WorksheetReport
  class NightlyReport
    attr_reader :published_total

    def initialize(client, &reschedule)
      @client = client
      @reschedule = reschedule
    end

    def run(ids)
      publish(ids)
    rescue WorksheetClient::Unavailable
      retry_ids = ids.dup
      @reschedule.call(-> { publish(retry_ids) })
    end

    private

    def publish(ids)
      @published_total = WorksheetReport.account_total(@client, ids)
    end
  end
end
