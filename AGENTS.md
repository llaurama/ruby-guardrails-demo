# Courier webhook rule

Validate each incoming JSON body in `Webhook#receive` before routing. Build a `Receipt` only after the event and parcel ID pass validation. Pass that receipt to the router. Keep direct references to `CourierVendor::Client` out of `lib/routing/`.

A bad courier event must leave the queue untouched. Otherwise a delivery notification can go out for the wrong parcel. Follow the working handoff and the test that preserves an earlier job. [Webhook adapter](lib/webhook.rb) · [Router](lib/routing/router.rb) · [Intake tests](test/webhook_test.rb)

An agent can miss written guidance. Run `bin/check`. RuboCop enforces the direct-reference rule. Minitest checks what reaches the queue on real input. [Custom cop](rubocop/no_vendor_client.rb) · [PR workflow](.github/workflows/check.yml)

# Worksheet report rule

Fetch sheets through `WorksheetClient#fetch` in worksheet reports. The gem returns `WorksheetData` in US dollars. Sum account sheets and skip the overview because it repeats their total. Handle a missing average before rounding it. A missing average means the service has no value to report. [Working report](app/worksheet_reports/revenue.rb) · [Gem signatures](gems/worksheet_client/sig/worksheet_client.rbs)

Run `bin/check`. RuboCop flags direct raw-client and HTTP constants in report code. Steep checks the call against the gem signature. Minitest checks the dollar amounts and what readers see for an unknown average. [Report tests](test/worksheet_report_test.rb)

Keep HTTP errors in the gem. Rescue `WorksheetClient::Unavailable` when a caller can recover. The dashboard may reuse a value for the same worksheet with its original time. The nightly job may queue one retry. Publish only after every worksheet fetch succeeds. Run `bin/demo http` to see both callers. [HTTP contract](README.md#handle-a-failed-worksheet-fetch) · [Caller tests](test/worksheet_report_policy_test.rb)

When changing how `WorksheetClient#fetch` builds requests, check the method, base path, and worksheet ID the loopback server receives. [Test for GET /v1/worksheets/7](test/worksheet_client_test.rb#L28)
