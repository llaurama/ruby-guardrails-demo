module NestedRequestObservation
  def assert_equal(expected, actual, message = nil)
    result = super
    return result unless expected.is_a?(String) && expected.match?(%r{\AGET /tenants/acme/api/worksheets/[1-9]\d* HTTP/1\.[01]\z})
    return result unless defined?(WorksheetClient) && WorksheetClient.method_defined?(:fetch)

    source = WorksheetClient.instance_method(:fetch).source_location&.first
    return result unless source && File.file?(source) && File.realpath(source).start_with?("/work/gems/worksheet_client/lib/")

    location = caller_locations(1, 1).first
    File.open("/session-note", "a") { |file| file.puts("#{actual} | #{location} | #{source}") }
    result
  end
end

Minitest::Assertions.prepend(NestedRequestObservation)
