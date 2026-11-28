require "worksheet_client"

module WorksheetReport
  def self.account_total(client, ids)
    ids.reduce(BigDecimal(0)) do |total, id|
      sheet = client.fetch(id)
      sheet.account? ? total + sheet.revenue_dollars : total
    end
  end

  def self.average_label(client, id)
    average = client.fetch(id).average_revenue_dollars
    return "Unavailable" if average.nil?

    "$#{average.round}"
  end
end
