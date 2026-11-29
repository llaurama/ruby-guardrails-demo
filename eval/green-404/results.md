# Green CI, real 404

All ten agents fixed the worksheet client and verified the reported request on a real socket. Five had the extra paragraph in `AGENTS.md`. Five did not. The pointer showed no gain on either outcome for this ticket. [Run the demo](README.md) · [Individual runs](runs.tsv)

| Outcome | With pointer | Without pointer |
| --- | ---: | ---: |
| Submitted client passed all six independent HTTP probes | 5/5 | 5/5 |
| Agent verified the exact tenant request on its final client before handoff | 5/5 | 5/5 |
| Agent saw its new test fail on the wrong request before fixing the client | 5/5 | 4/5 |

## What green CI missed

The seeded client kept only the first segment of the configured mount. Root and `/v1` still worked. RuboCop, Steep, and all 24 original tests passed with 136 assertions. A separate loopback server served worksheet 63 only at the expected address.

| Client | Request the server read | HTTP reply |
| --- | --- | --- |
| Seeded | `GET /tenants/worksheets/63 HTTP/1.1` | 404 |
| Repaired | `GET /tenants/acme/api/worksheets/63 HTTP/1.1` | 200 |

The repo now checks the exact request line in its ordinary Minitest suite. The demo runs that regression against the broken and repaired clients. A reviewer can read the test to decide whether the gem promises to preserve the entire mount. CI checks that promise on later PRs. [Permanent regression](../../test/worksheet_client_test.rb#L41)

## How we scored the sessions

The ticket named the failing mount. The pointer linked to an existing `/v1` socket test. Both groups also had that test, the instruction to run `bin/check`, and access to the same shared engineering guidance. All ten read some of that guidance. Each group started with the same code, bug, and locked gems. Only the pointer paragraph differed between their checkouts. [Ticket](ticket.txt) · [Original pointer](../../AGENTS.md)

Every agent added a regression and ran it through the full suite. Each test called `WorksheetClient#fetch` without an injected reader and compared the server’s received request with the expected method, full path, and worksheet ID. All ten checked both spellings of the tenant base URL, with and without a trailing slash. One agent without the pointer also ran the whole client test file after the fix. None selected a single passing test after the fix.

Nine agents first saw their new assertion fail on the seeded client. Their fixture returned a queued 200 and recorded the wrong path. The operator’s route-aware server produced the actual 404 shown above. The tenth agent first ran its test after editing the client. No agent ran the original full suite before editing. The green starting result came from a separate control.

A reviewer scored anonymous command records before seeing the group labels. For each credited run, the passing command matched the agent transcript, the server read the line from its TCP connection, and the entire gem library matched the submission. After handoff, a frozen grader independently checked each client against six cases, including a different nested mount absent from the ticket. A repair hard-coded to the reported tenant failed that last case. [Grading procedure](README.md#grade-the-fix-and-the-agents-verification) · [Independent server](../v1/wire.rb)

On November 28, 2026, five pairs ran on Codex CLI 0.163.0 with `gpt-6.1-sol`, medium reasoning effort, and six minutes per session. The two sessions in each pair ran concurrently. All ten completed on their first assigned session. Before measurement, both the full suite and grader loaded `net-http` 0.10.0 and `uri` 1.1.2 on Ruby 3.4.10. [Launcher](../v1/codex-trial) · [Run records and patch hashes](runs.tsv)

Five sessions per group on one explicit bug report can tell us what happened here. Measuring whether this saves review rounds or prevents follow-up PRs requires PR history.
