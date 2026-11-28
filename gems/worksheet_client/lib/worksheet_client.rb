require "bigdecimal"
require "json"
require "net/http"
require "zlib"

class WorksheetData < Data.define(:worksheet_type, :revenue_dollars, :average_revenue_dollars)
  def account? = worksheet_type == "account"
  def overview? = worksheet_type == "overview"
end

class WorksheetClient
  class Error < StandardError; end
  class NotFound < Error; end
  class Unavailable < Error; end
  class InvalidPayload < Error; end

  class UnexpectedStatus < Error
    attr_reader :status

    def initialize(status)
      @status = status
      super("unexpected worksheet HTTP status #{status}")
    end
  end

  def initialize(base_url, &get)
    @base_url = base_url.delete_suffix("/") + "/"
    @get = get
  end

  def fetch(id)
    raise ArgumentError, "expected a positive worksheet ID" unless id.is_a?(Integer) && id.positive?

    uri = URI.join(@base_url, "worksheets/#{id}")
    raise ArgumentError, "expected an HTTP or HTTPS base URL" unless uri.is_a?(URI::HTTP)

    parse(read_body(uri))
  end

  private

  def read_body(uri)
    get = @get
    return get.call(uri) if get

    host = uri.hostname || raise(ArgumentError, "expected a host in the base URL")
    response = Net::HTTP.start(host, uri.port, use_ssl: uri.is_a?(URI::HTTPS),
                               open_timeout: 1, read_timeout: 1, write_timeout: 1,
                               max_retries: 0, ignore_eof: false) do |http|
      http.request_get(uri.request_uri) { |headers| check_status(headers.code) }
    end
    response.body
  rescue Timeout::Error, EOFError, SocketError, Errno::ECONNREFUSED, Errno::ECONNRESET,
         Errno::ECONNABORTED, Errno::EPIPE, Errno::ETIMEDOUT, Errno::ENETUNREACH, Errno::EHOSTUNREACH
    raise Unavailable, "worksheet connection failed"
  rescue Net::HTTPBadResponse, Net::HTTPHeaderSyntaxError, Zlib::DataError, Zlib::BufError
    raise InvalidPayload, "invalid worksheet HTTP response"
  end

  def check_status(code)
    case code
    when "200" then return
    when "404" then raise NotFound, "worksheet does not exist"
    when "503" then raise Unavailable, "worksheet service unavailable"
    else raise UnexpectedStatus.new(code.to_i)
    end
  end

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
