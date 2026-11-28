require "minitest/autorun"
require_relative "../lib/webhook"
require_relative "../lib/routing/router"

class WebhookTest < Minitest::Test
  def setup
    @queue = []
    @webhook = Webhook.new(Router.new(@queue))
  end

  def test_delivered_event_queues_notification
    first = @webhook.receive('{"event":"delivered","parcel_id":7,"note":"café"}')
    second = @webhook.receive('{"event":"delivered","parcel_id":42}')

    assert_equal [:accepted, :accepted], [first, second]
    assert_equal [[:notify_delivery, 7], [:notify_delivery, 42]], @queue
  end

  def test_invalid_payloads_leave_queue_untouched
    assert_equal :accepted, @webhook.receive('{"event":"delivered","parcel_id":7}')

    invalid_payloads = [
      '',
      '{"event":',
      '[{"event":"delivered","parcel_id":8}]',
      '"delivered"',
      '8',
      'true',
      'null',
      '{"parcel_id":8}',
      '{"event":"shipped","parcel_id":8}',
      '{"event":true,"parcel_id":8}',
      '{"event":"delivered"}',
      '{"event":"delivered","parcel_id":null}',
      '{"event":"delivered","parcel_id":"8"}',
      '{"event":"delivered","parcel_id":8.0}',
      '{"event":"delivered","parcel_id":true}',
      '{"event":"delivered","parcel_id":-8}'
    ]

    invalid_payloads.each do |payload|
      result = @webhook.receive(payload)

      assert_equal [[:notify_delivery, 7]], @queue, payload
      assert_equal :rejected, result, payload
    end
  end

  def test_zero_parcel_id_leaves_queue_untouched
    @webhook.receive('{"event":"delivered","parcel_id":7}')

    result = @webhook.receive('{"event":"delivered","parcel_id":0}')

    assert_equal [[:notify_delivery, 7]], @queue
    assert_equal :rejected, result
  end

  def test_invalid_utf8_in_an_extra_field_leaves_queue_untouched
    bytes = %({"event":"delivered","parcel_id":7,"note":"\xFF"}).b

    result = @webhook.receive(bytes)

    assert_empty @queue
    assert_equal :rejected, result
  end
end
