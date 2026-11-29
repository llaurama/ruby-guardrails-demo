require "minitest/autorun"
require "worksheet_client"
require_relative "../examples/worksheet_server"

class WorksheetClientTest < Minitest::Test
  BASE_URL = "https://worksheets.example.test/v1"

  def test_fetch_requests_the_worksheet_and_converts_integer_usd_cents
    client = WorksheetClient.new(BASE_URL) do |uri|
      assert_equal "#{BASE_URL}/worksheets/7", uri.to_s
      '{"worksheet_type":"account","revenue_cents":12345,"average_revenue_cents":625}'
    end

    sheet = client.fetch(7)
    assert_instance_of WorksheetData, sheet
    assert_predicate sheet, :account?
    refute_predicate sheet, :overview?
    assert_instance_of BigDecimal, sheet.revenue_dollars
    assert_equal BigDecimal("123.45"), sheet.revenue_dollars
    assert_equal BigDecimal("6.25"), sheet.average_revenue_dollars
  end

  def test_http_get_preserves_null_and_zero_averages
    WorksheetServer.open do |url, replies, requests|
      client = WorksheetClient.new("#{url}/v1")
      replies << [200, '{"worksheet_type":"overview","revenue_cents":123,"average_revenue_cents":null}']
      unknown = client.fetch(7)
      assert_equal "GET /v1/worksheets/7 HTTP/1.1", requests.pop(true)
      assert_predicate unknown, :overview?
      refute_predicate unknown, :account?
      assert_equal BigDecimal("1.23"), unknown.revenue_dollars
      assert_nil unknown.average_revenue_dollars

      replies << [200, '{"worksheet_type":"account","revenue_cents":0,"average_revenue_cents":0}']
      zero = client.fetch(7)
      assert_instance_of BigDecimal, zero.average_revenue_dollars
      assert_equal BigDecimal("0"), zero.average_revenue_dollars
    end
  end

  def test_http_get_keeps_the_full_mount_path
    WorksheetServer.open do |url, replies, requests|
      replies << [200, '{"worksheet_type":"account","revenue_cents":200,"average_revenue_cents":null}']
      WorksheetClient.new("#{url}/tenants/acme/api/").fetch(63)
      assert_equal "GET /tenants/acme/api/worksheets/63 HTTP/1.1", requests.pop(true)
    end
  end

  def test_rejects_malformed_bodies_and_wrong_wire_types
    [
      "{", "[]",
      '{"worksheet_type":"account","revenue_cents":100}',
      '{"worksheet_type":"account","revenue_cents":"100","average_revenue_cents":null}',
      '{"worksheet_type":"account","revenue_cents":100,"average_revenue_cents":2.5}',
      '{"worksheet_type":"unknown","revenue_cents":100,"average_revenue_cents":null}'
    ].each do |body|
      assert_raises(WorksheetClient::InvalidPayload) { fetch(body) }
    end
  end

  def test_http_status_and_invalid_bodies_map_to_gem_errors
    WorksheetServer.open do |url, replies|
      client = WorksheetClient.new(url)
      cases = [
        [404, "bad body", WorksheetClient::NotFound], [503, "bad body", WorksheetClient::Unavailable],
        [200, "{", WorksheetClient::InvalidPayload], [200, "[]", WorksheetClient::InvalidPayload]
      ]
      cases.each do |code, body, error|
        replies << [code, body]
        assert_raises(error) { client.fetch(7) }
      end
      [401, 302, 418].each do |code|
        replies << [code, ""]
        error = assert_raises(WorksheetClient::UnexpectedStatus) { client.fetch(7) }
        assert_equal code, error.status
      end
    end
  end

  def test_a_dropped_connection_leaves_the_next_response_for_a_second_fetch
    WorksheetServer.open do |url, replies|
      replies << :disconnect << [200, '{"worksheet_type":"account","revenue_cents":123,"average_revenue_cents":0}']
      client = WorksheetClient.new(url)
      assert_raises(WorksheetClient::Unavailable) { client.fetch(7) }
      assert_equal BigDecimal("1.23"), client.fetch(7).revenue_dollars
    end
  end

  def test_a_corrupt_gzip_response_is_an_invalid_payload
    WorksheetServer.open do |url, replies|
      replies << [200, "broken gzip", "Content-Encoding: gzip"]
      error = assert_raises(WorksheetClient::InvalidPayload) { WorksheetClient.new(url).fetch(7) }
      assert_kind_of Zlib::DataError, error.cause
    end
  end

  def test_a_silent_peer_times_out_while_reading_or_opening_tls
    WorksheetServer.open do |url, replies|
      [[url, Net::ReadTimeout], [url.sub("http:", "https:"), Net::OpenTimeout]].each do |address, timeout|
        replies << :stall
        error = assert_raises(WorksheetClient::Unavailable) { WorksheetClient.new(address).fetch(7) }
        assert_kind_of timeout, error.cause
      end
    end
  end

  def test_an_unrelated_reader_bug_reaches_the_caller
    client = WorksheetClient.new(BASE_URL) { raise ArgumentError, "reader bug" }
    assert_raises(ArgumentError) { client.fetch(7) }
  end

  def test_invalid_id_stops_before_requesting_a_worksheet
    client = WorksheetClient.new(BASE_URL) { flunk "unexpected HTTP request" }
    [0, "7"].each { |id| assert_raises(ArgumentError) { client.fetch(id) } }
  end

  private

  def fetch(body)
    WorksheetClient.new(BASE_URL) { body }.fetch(7)
  end
end
