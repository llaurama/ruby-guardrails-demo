class Router
  def initialize(queue)
    @queue = queue
  end

  def route(receipt)
    @queue << [:notify_delivery, receipt.parcel_id]
  end
end
