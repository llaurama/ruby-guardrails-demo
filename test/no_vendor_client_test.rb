require "json"
require "minitest/autorun"
require "open3"
require "rbconfig"

class NoVendorClientTest < Minitest::Test
  VENDOR_REFERENCES = <<~RUBY_SOURCE
    CourierVendor::Client.new
    client_class = ::CourierVendor::Client
  RUBY_SOURCE

  def test_flags_direct_vendor_client_references_in_routing
    offenses = cop_names("lib/routing/probe.rb", VENDOR_REFERENCES)

    assert_equal ["Guardrails/NoVendorClient", "Guardrails/NoVendorClient"], offenses
  end

  def test_allows_other_constants_in_routing
    source = <<~RUBY_SOURCE
      Other::CourierVendor::Client.new
      CourierVendor::ClientFactory.new
      "CourierVendor::Client"
    RUBY_SOURCE

    assert_empty cop_names("lib/routing/probe.rb", source)
  end

  def test_allows_the_same_vendor_references_outside_routing
    assert_empty cop_names("lib/probe.rb", VENDOR_REFERENCES)
  end

  def test_worksheet_reports_use_the_gem_for_http
    clients = "WorksheetVendor::Client\n::Net::HTTP\nFaraday\nHTTParty\n"
    report = "app/worksheet_reports/probe.rb"

    assert_equal ["Guardrails/UseWorksheetClient"] * 4, cop_names(report, clients)
    assert_empty cop_names(report, "WorksheetClient\nOther::Faraday\n")
    assert_empty cop_names("gems/worksheet_client/lib/probe.rb", clients)
  end

  private

  def cop_names(path, source)
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby, Gem.bin_path("rubocop", "rubocop"),
      "--format", "json", "--stdin", path,
      chdir: File.expand_path("..", __dir__), stdin_data: source
    )

    assert_includes [0, 1], status.exitstatus, stderr
    offenses = JSON.parse(stdout).fetch("files").fetch(0).fetch("offenses")
    offenses.map { |offense| offense.fetch("cop_name") }
  end
end
