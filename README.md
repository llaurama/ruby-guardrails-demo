# Ruby guardrails demo

```sh
cd ~/ruby-guardrails-demo
bin/check
bin/demo
```

`bin/check` runs RuboCop and Minitest. `bin/demo` shows a green run and two deliberate failures in a temporary copy of the last commit. On this machine both commands use the cached Ruby 3.4 Docker image and the gems already installed in `vendor/bundle`. Both run offline.

A reviewer on the fictional courier team wrote, "This webhook queued a delivery notification for parcel zero. Validate the body before you hand it to the router."

## Where to look

1. Read the rule an agent sees, then follow a valid body to its queued job. [Agent guidance](AGENTS.md) · [Webhook adapter](lib/webhook.rb) · [Router](lib/routing/router.rb)
2. Read the constant matcher and its path filter. The same vendor reference fails inside routing and passes outside it. [Custom cop](rubocop/no_vendor_client.rb) · [RuboCop config](.rubocop.yml) · [Cop tests](test/no_vendor_client_test.rb)
3. Find the zero-ID test. It starts with a real queued job and compares the entire queue after the next webhook. [Intake tests](test/webhook_test.rb)
4. Follow the PR job to the same command you just ran. [Workflow](.github/workflows/check.yml) · [Local check](bin/check)

## Choose the check

| Use | When | In this repo |
| --- | --- | --- |
| Instructions | A contributor needs the reason and a good example. | Tell the agent why the router takes a `Receipt`. |
| Lint | You can name a forbidden code pattern and the paths where it matters. | Flag the vendor client constant under `lib/routing/`. |
| Runtime validation | The input comes from outside the program. | Parse the body and check the event name and parcel ID before routing. |
| Regression test | A reviewer can describe the outcome that must hold. | Send raw JSON through intake and inspect the queue. |
| Human review | The decision depends on intent or an exception. | Decide whether a new courier event deserves a customer notification. |

## Follow one delivery

For `{"event":"delivered","parcel_id":7}`, `Webhook#receive` checks the UTF-8 JSON body and the two required fields. The event must be `"delivered"` and the ID must be a positive integer. The adapter ignores extra fields after parsing. It builds a `Receipt`, passes it to `Router#route`, and returns `:accepted`. The router appends `[:notify_delivery, 7]` to an array. A bad body returns `:rejected` and preserves existing jobs. The tests use the real adapter, router, and queue. [Minitest unit tests](https://github.com/minitest/minitest/blob/v5.27.0/README.rdoc#unit-tests)

The cop visits constant nodes in Ruby's syntax tree. It recognizes both `CourierVendor::Client` and `::CourierVendor::Client`, including a bare reference with no method call. A string containing the same text passes. An alias defined elsewhere, a client passed as an argument, or a name resolved with `const_get` can escape the matcher. The cop cannot tell which objects Ruby uses at runtime or whether a job reached the queue. [Writing a cop](https://docs.rubocop.org/rubocop/latest/development.html) · [Node patterns](https://docs.rubocop.org/rubocop-ast/latest/node_pattern.html) · [Cop-specific file scopes](https://docs.rubocop.org/rubocop/latest/configuration/include_exclude.html#cop-specific-include-and-exclude)

## Read the two failures

| Change in the temporary copy | Evidence from `bin/check` |
| --- | --- |
| A. Add `CourierVendor::Client.new` to a routing file. | RuboCop names the file and reports `Guardrails/NoVendorClient`. The check exits at lint. |
| B. Restore clean routing and change the ID check from positive to nonnegative. | RuboCop passes. Minitest finds an extra `[:notify_delivery, 0]` after the job for parcel 7. |

`bin/demo` checks each exit code and looks for those specific failures. It exits successfully when both guardrails catch their own example. [Demo script](bin/demo)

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
