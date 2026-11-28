Gem::Specification.new do |spec|
  spec.name = "worksheet_client"
  spec.version = "0.1.0"
  spec.summary = "Fetch fictional worksheets as Ruby value objects"
  spec.authors = ["Ruby guardrails demo"]
  spec.required_ruby_version = ">= 3.4"
  spec.files = Dir["lib/**/*.rb", "sig/**/*"]
  spec.add_dependency "bigdecimal", ">= 3.1"
  spec.add_dependency "json", ">= 2.9"
  spec.add_dependency "net-http", "~> 0.6"
end
