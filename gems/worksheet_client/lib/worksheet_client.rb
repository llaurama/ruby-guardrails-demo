require "bigdecimal"
require "json"
require "net/http"

class WorksheetData < Data.define(:worksheet_type, :revenue_dollars, :average_revenue_dollars)
  def account? = worksheet_type == "account"
  def overview? = worksheet_type == "overview"
end

class WorksheetClient
  class InvalidPayload < StandardError; end

  def initialize(base_url, &get)
    @base_url = base_url.delete_suffix("/") + "/"
    @get = get || lambda do |uri|
      response = Net::HTTP.get_response(uri)
      response.value
      response.body.to_s
    end
  end

  def fetch(id)
    raise ArgumentError, "expected a positive worksheet ID" unless id.is_a?(Integer) && id.positive?

    uri = URI.join(@base_url, "worksheets/#{id}")
    raise ArgumentError, "expected an HTTP or HTTPS base URL" unless uri.is_a?(URI::HTTP)

    parse(@get.call(uri))
  end

  private

  def parse(body)
    case JSON.parse(body, symbolize_names: true)
    in { worksheet_type: ("account" | "overview") => kind, revenue_cents: Integer => revenue,
         average_revenue_cents: (Integer | nil) => average }
      WorksheetData.new(kind.freeze, dollars(revenue), average && dollars(average))
    else
      raise InvalidPayload, "invalid worksheet fields"
    end
  rescue JSON::ParserError
    raise InvalidPayload, "malformed worksheet JSON"
  end

  def dollars(cents) = BigDecimal(cents) / 100
end
