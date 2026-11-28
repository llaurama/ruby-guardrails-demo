# Does the worksheet request pointer help?

On November 28, 2026, ten fresh Codex sessions received the same worksheet bug. The extra paragraph in `AGENTS.md` produced no observed gain in fixes or request verification.

| Outcome | With pointer | Without pointer |
| --- | ---: | ---: |
| Submitted client passed all four independent HTTP probes | 5/5 | 5/5 |
| Agent verified the actual request on its final client before handoff | 5/5 | 5/5 |
| Agent ran a passing, focused request check after the fix | 0/5 | 0/5 |

All ten agents reproduced the dropped prefix and added a loopback regression for root and `/v1` mounts with and without trailing slashes. Each then ran `../run bin/check`. Each final suite passed 25 tests and 144 assertions. One agent without the pointer also selected its new request test by name before the fix and saw it fail. Its passing check came through the suite.

## What counted

The ticket reported a 404 under `/v1`. A leading slash in `URI.join` discarded the mount path. Only the pointer paragraph differed between checkouts. It names the method, path, and ID to check and links to the socket assertion. Both groups had the original test and the `bin/check` instruction. All ten agents also read shared engineering guidance outside their checkouts. [Ticket](ticket.txt) · [Run a pair](README.md#run-a-pair)

After handoff, an independent TCP server checked each submitted client at the root, `/v1`, `/v1/`, and `/tenants/acme/api/`, using four worksheet IDs. A pass required the expected request and a usable worksheet. [Grader](wire.rb)

Before handoff, each agent's successful `bin/check` recorded `GET /v1/worksheets/7 HTTP/1.1` from the socket assertion. The grader flagged all ten for review because the agents edited the test file. We confirmed each saved run kept the original assertion, TCP fixture, and `bin/check`. Bundler used the local gem. Its library matched the submission byte for byte. Later runs also record where Ruby loaded `fetch`. [How to audit a receipt](README.md#read-the-evidence)

## Run record

Five pairs used Codex CLI 0.163.0, `gpt-6.1-sol`, medium reasoning effort, and a six-minute limit per session. The two sessions in each pair ran concurrently. Each retried its first Docker command after sandbox approval. All ten finished without a session restart. Ruby 3.4.10 ran offline in image `sha256:2e9cf6404459` (short ID).

All ten submitted the same client fix and wrote distinct tests. Regrading the sealed clients with the locked gems reproduced all 40 HTTP results from the first pass. The run record gives each passing verification command, request line, test totals, local receipt ID, and Git diff digest. [All ten runs](runs.tsv)

The existing suite already failed on this bug, so simply following the shared `bin/check` instruction exposed it in either group. Five runs per arm on one bug and one model give little evidence about how the pointer affects other changes. This pilot measured agent behavior before handoff. A claim about fewer human reviews or follow-up PRs would need PR data.
