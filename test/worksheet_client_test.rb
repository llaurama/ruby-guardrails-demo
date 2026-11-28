require "minitest/autorun"
require "minitest/mock"
require "worksheet_client"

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

  def test_null_and_zero_averages_keep_their_distinct_meanings
    unknown = fetch('{"worksheet_type":"overview","revenue_cents":0,"average_revenue_cents":null}')
    assert_predicate unknown, :overview?
    refute_predicate unknown, :account?
    assert_nil unknown.average_revenue_dollars

    zero = fetch('{"worksheet_type":"account","revenue_cents":0,"average_revenue_cents":0}')
    assert_instance_of BigDecimal, zero.average_revenue_dollars
    assert_equal BigDecimal("0"), zero.average_revenue_dollars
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

  def test_http_error_stops_before_parsing_the_response
    not_found = Net::HTTPNotFound.new("1.1", "404", "Not Found")
    Net::HTTP.stub(:get_response, not_found) do
      assert_raises(Net::HTTPClientException) { WorksheetClient.new(BASE_URL).fetch(7) }
    end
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
