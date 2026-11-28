# Courier webhook rule

Validate each incoming JSON body in `Webhook#receive` before routing. Build a `Receipt` only after the event and parcel ID pass validation. Pass that receipt to the router. Keep direct references to `CourierVendor::Client` out of `lib/routing/`.

A bad courier event must leave the queue untouched. Otherwise a delivery notification can go out for the wrong parcel. Follow the working handoff and the test that preserves an earlier job. [Webhook adapter](lib/webhook.rb) · [Router](lib/routing/router.rb) · [Intake tests](test/webhook_test.rb)

An agent can miss written guidance. Run `bin/check`. RuboCop enforces the direct-reference rule. Minitest checks what reaches the queue on real input. [Custom cop](rubocop/no_vendor_client.rb) · [PR workflow](.github/workflows/check.yml)
