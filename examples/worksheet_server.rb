require "socket"

module WorksheetServer
  def self.open
    TCPServer.open("127.0.0.1", 0) do |listener|
      replies = Queue.new
      requests = Queue.new
      worker = Thread.new do
        loop do
          peer = listener.accept
          begin
            reply(peer, replies.pop(true), requests)
          ensure
            peer.close
          end
        end
      end
      begin
        yield "http://127.0.0.1:#{listener.addr[1]}", replies, requests
      ensure
        worker.kill.join
      end
    end
  end

  def self.reply(peer, response, requests)
    return peer.read if response == :stall

    headers = peer.gets("\r\n\r\n")
    requests << headers.lines.first.chomp
    return if response == :disconnect

    status, body, *extra_headers = response
    lines = ["HTTP/1.1 #{status} Fixture", *extra_headers, "Content-Length: #{body.bytesize}", "Connection: close"]
    peer.write([*lines, "", body].join("\r\n"))
  end
end
