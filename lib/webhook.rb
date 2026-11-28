require "json"

Receipt = Data.define(:parcel_id)

class Webhook
  def initialize(router)
    @router = router
  end

  def receive(raw_json)
    payload = parse_body(raw_json)
    return :rejected unless payload.is_a?(Hash) && payload["event"] == "delivered"

    parcel_id = payload["parcel_id"]
    return :rejected unless parcel_id.is_a?(Integer) && parcel_id.positive?

    @router.route(Receipt.new(parcel_id))
    :accepted
  end

  private

  def parse_body(raw_json)
    text = raw_json.dup.force_encoding(Encoding::UTF_8)
    JSON.parse(text) if text.valid_encoding?
  rescue JSON::ParserError
    nil
  end
end
