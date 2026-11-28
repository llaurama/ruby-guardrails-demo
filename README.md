# Ruby guardrails demo

```sh
cd ~/ruby-guardrails-demo
bin/check
bin/demo worksheet
```

`bin/check` runs RuboCop, Steep, then Minitest. `bin/demo worksheet` removes a nil guard from the report in a temporary copy of the last commit, runs the check, restores the guard, and runs it again. Use `bin/demo` to include the courier examples. On this machine the commands run offline with the cached Ruby 3.4 Docker image and gems.

## Where to look

1. Start with the two review rules and their working examples. [Agent guidance](AGENTS.md)
2. Follow `average_revenue_dollars` from the local gem’s signature to the line that rounds it in the consuming app. [Gem signature](gems/worksheet_client/sig/worksheet_client.rbs) · [Report](app/worksheet_reports/revenue.rb) · [Steep targets](Steepfile)
3. Trace a courier body through validation to the queue, then read the zero-ID regression. [Webhook](lib/webhook.rb) · [Router](lib/routing/router.rb) · [Intake tests](test/webhook_test.rb)
4. Compare which constants the cops match with where the config enables each rule. [Courier cop](rubocop/no_vendor_client.rb) · [Worksheet cop](rubocop/use_worksheet_client.rb) · [File scopes](.rubocop.yml) · [Cop tests](test/no_vendor_client_test.rb)

## Choose the check

| Use | When | In this repo |
| --- | --- | --- |
| Instructions | A contributor needs the reason and a good example. | Tell the agent why the router takes a `Receipt`. |
| Lint | You can name a forbidden code pattern and the paths where it matters. | Flag the vendor client constant under `lib/routing/`. |
| Static typing | A checked caller needs to honor a method’s return type. | Steep flags rounding an average that can be `nil`. |
| Runtime validation | The input comes from outside the program. | Parse the body and check the event name and parcel ID before routing. |
| Regression test | A reviewer can describe the outcome that must hold. | Send raw JSON through intake and inspect the queue. |
| Human review | The decision depends on intent or an exception. | Decide whether a new courier event deserves a customer notification. |

## Follow a worksheet from cents to the report

The app depends on a local gem through Bundler. `WorksheetClient#fetch(id)` requests `GET /worksheets/<id>` and validates the JSON. The worksheet type is `account` or `overview`. Revenue is integer USD cents. The average field is required and accepts integer cents or JSON `null`. The gem converts cents to exact decimal dollars and preserves `null` as Ruby `nil`. The tests supply the HTTP response body in memory. [Gem](gems/worksheet_client/lib/worksheet_client.rb) · [Client tests](test/worksheet_client_test.rb)

The report totals account sheets and skips the overview that repeats their total. It displays a whole-dollar average. Zero displays as `$0`. An unknown average displays as `Unavailable`. The gem ships the `BigDecimal?` signature in `sig/`. Steep reads it from the Bundler dependency when checking the app. Minitest checks the actual report total, so a second division by 100 fails even though its result is still a decimal. [Report tests](test/worksheet_report_test.rb) · [Shipping RBS in a gem](https://github.com/ruby/rbs/blob/master/docs/gem.md) · [Steep](https://github.com/soutaro/steep)

The worksheet cop flags direct references to the fictional `WorksheetVendor::Client`, `Net::HTTP`, `Faraday`, and `HTTParty` inside `app/worksheet_reports/`. The gem owns HTTP. Aliases, injected clients, dynamic lookups, and other HTTP libraries can escape this static rule.

## Follow one delivery

For `{"event":"delivered","parcel_id":7}`, `Webhook#receive` checks the UTF-8 JSON body and the two required fields. The event must be `"delivered"` and the ID must be a positive integer. The adapter ignores extra fields after parsing. It builds a `Receipt`, passes it to `Router#route`, and returns `:accepted`. The router appends `[:notify_delivery, 7]` to an array. A bad body returns `:rejected` and preserves existing jobs. The tests use the real adapter, router, and queue. [Minitest unit tests](https://github.com/minitest/minitest/blob/v5.27.0/README.rdoc#unit-tests)

The cop visits constant nodes in Ruby's syntax tree. It recognizes both `CourierVendor::Client` and `::CourierVendor::Client`, including a bare reference with no method call. A string containing the same text passes. An alias defined elsewhere, a client passed as an argument, or a name resolved with `const_get` can escape the matcher. The cop cannot tell which objects Ruby uses at runtime or whether a job reached the queue. [Writing a cop](https://docs.rubocop.org/rubocop/latest/development.html) · [Node patterns](https://docs.rubocop.org/rubocop-ast/latest/node_pattern.html) · [Cop-specific file scopes](https://docs.rubocop.org/rubocop/latest/configuration/include_exclude.html#cop-specific-include-and-exclude)

## Read the failures

| Change in the temporary copy | Evidence from `bin/check` |
| --- | --- |
| A. Add `CourierVendor::Client.new` to a routing file. | RuboCop names the file and reports `Guardrails/NoVendorClient`. The check exits at lint. |
| B. Restore clean routing and change the ID check from positive to nonnegative. | RuboCop passes. Minitest finds an extra `[:notify_delivery, 0]` after the job for parcel 7. |
| C. Remove the report’s guard before `average.round`. | RuboCop passes. Steep points to the report and reports `Ruby::NoMethod` on `BigDecimal \| nil`. Restoring the guard makes the same command pass with the same gem signature. |

`bin/demo` checks each failure’s exit code and diagnostic, then requires a final green run. [Demo script](bin/demo) · [Local check](bin/check)

## Require the PR check and two approvals

The PR workflow installs the locked gems and runs `bin/check`. Its job reports the status `courier-guardrails`. The workflow defines the check. A branch rule makes it a condition for merging. [GitHub Actions for Ruby](https://docs.github.com/en/actions/tutorials/build-and-test-code/ruby)

On a hosted repo, an admin can let the workflow pass on a PR, then edit the target branch's existing protection rule under **Settings → Branches**. Enable **Require status checks to pass before merging** and select `courier-guardrails` from GitHub Actions. Keep **Require a pull request before merging** and **Require approvals** enabled with the count at **2**. Save the rule. GitHub lists checks that succeeded in that repo within the past seven days. [Branch protection settings](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/managing-a-branch-protection-rule) · [Required check eligibility](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/troubleshooting-required-status-checks)

## Set up a fresh copy

With Ruby 3.4 and Bundler on your path, run `bundle install` once, then `bin/check`. For Docker, run the following from the repo root. Only setup downloads gems.

```sh
docker run --rm -v "$PWD:/demo:z" -w /demo -e BUNDLE_PATH=vendor/bundle ruby:3.4 bundle install
bin/check
```

For the review practice behind the demo, Will Larson describes reading verification evidence first and using it to decide where a change needs a closer look. [Shipping 100+ PRs to production in a week](https://lethain.com/passing-100-prs-in-a-week/)
