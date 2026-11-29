require "socket"
require "timeout"

cases = [["", 19], ["/v1", 7], ["/v1/", 28], ["/tenants/acme/api/", 63]]
cases += [["/tenants/acme/api", 24], ["/regions/eu/reports/v2/", 106]] if ARGV == ["nested"]

def check(prefix, id)
  expected = "GET #{prefix.delete_suffix("/")}/worksheets/#{id} HTTP/1.1"
  received = nil
  sent = nil
  ok = false
  TCPServer.open("127.0.0.1", 0) do |listener|
    base = "http://127.0.0.1:#{listener.addr[1]}#{prefix}"
    child = fork do
      listener.close
      require "/client/worksheet_client"
      sheet = WorksheetClient.new(base).fetch(id)
      exit! (sheet.account? && sheet.revenue_dollars == 2 ? 0 : 1)
    rescue WorksheetClient::NotFound
      exit! 1
    end
    begin
      Timeout.timeout(4) do
        peer = listener.accept
        begin
          received = peer.gets("\r\n\r\n", 16_384)&.lines&.first&.chomp
          status = received == expected ? "200 OK" : "404 Not Found"
          body = '{"worksheet_type":"account","revenue_cents":200,"average_revenue_cents":null}'
          peer.write("HTTP/1.1 #{status}\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
          sent = status
        ensure
          peer.close
        end
        _, status = Process.wait2(child)
        child = nil
        ok = received == expected && status.success?
      end
    rescue Timeout::Error, SystemCallError, IOError => error
      warn error.message
    ensure
      if child
        Process.kill("KILL", child)
        Process.wait(child)
      end
    end
  end
  puts "#{ok ? "PASS" : "FAIL"} expected #{expected.inspect} received #{received.inspect} sent #{sent.inspect}"
  ok
end

exit(cases.map { |prefix, id| check(prefix, id) }.all? ? 0 : 1)
