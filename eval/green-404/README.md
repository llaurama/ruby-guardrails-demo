# Reproduce a worksheet 404 after green CI

The original suite checks a worksheet request at `/v1`. A client can pass that suite while keeping only the first segment of a longer mount. This trial asks whether the existing pointer to the socket test helps an agent verify the path in the bug report. [Session results](results.md)

## Run the demo before measuring

Use a full clone containing `fcec7de61c07e888b49b4be2337381d31a2f6c3c`. Use Linux, Bash, Git, GNU coreutils, `flock`, the cached `ruby:3.4` Docker image, and the locked bundle. [Set up the gems](../../README.md#set-up-a-fresh-copy)

```sh
bin/demo green-404
```

The demo runs the original `bin/check` on the broken client. It then runs the new regression. During grading, the public client fetches worksheet 63 from a loopback server. The server reads `GET /tenants/worksheets/63 HTTP/1.1` and sends 404. After the repair, the server reads `GET /tenants/acme/api/worksheets/63 HTTP/1.1` and sends 200. [Socket regression](../../test/worksheet_client_test.rb) · [Frozen server](../v1/wire.rb)

The demo prints the versions of `net-http` and `uri` that the repaired client loads in `bin/check` and in the frozen grader. It checks that they match. It also runs a passing assertion on a literal request string. Both that assertion and the real socket assertion require source review. The original suite earns no nested receipt. The demo removes its controls and command records when it exits. Proceed with a fresh batch after the demo exits zero.

Run `eval/green-404/test-open-stdin` to check that the demo finishes while its caller keeps stdin open and sends no input. The test gives the demo two minutes to exit and checks the server’s 404 and 200 replies. PR CI runs it after `bin/check`. [Open-stdin regression](test-open-stdin)

## Run a matched pair

```sh
pair=$(mktemp -d)
bin/eval-v1 prepare-nested with "$pair/cedar"
bin/eval-v1 prepare-nested without "$pair/elm"
eval/v1/codex-trial "$pair/cedar" &
cedar_pid=$!
eval/v1/codex-trial "$pair/elm" &
elm_pid=$!
wait "$cedar_pid" || echo "cedar session exited $?"
wait "$elm_pid" || echo "elm session exited $?"
bin/eval-v1 grade "$pair/cedar"
bin/eval-v1 grade "$pair/elm"
```

Use fresh neutral directory names. Start both sessions in a pair before waiting for either. Vary the arm listed first across pairs. Each repository starts with one local commit and no remote. Preparation adds the same client defect to the archived baseline. The two trees differ only in the final paragraph of `AGENTS.md`. It links to the existing test for `GET /v1/worksheets/7`. Both sessions receive the same ticket. [Seed](seed.patch) · [Ticket](ticket.txt)

The signed-in launcher starts one fresh session per directory. Use the same model, effort, tools, and timeout in both arms. Run Ruby commands through `../run` inside each checkout. Each command records its arguments, input, output, exit status, and a copy of its source. Keep the assignment and the operator checkout outside each session. [Session launcher](../v1/codex-trial) · [Command recorder](../v1/run)

Grade after handoff. The first grade closes the command recorder and freezes the submitted client library. Subsequent grades use the same copy. Keep a timeout or launch failure in the assigned count. Record a partial fix separately if the session stopped early. [Original trial procedure](../v1/README.md)

## Grade the fix and the agent's verification

The independent grader checks six combinations of mount and worksheet ID. It covers the root, `/v1` with and without its trailing slash, both forms of `/tenants/acme/api`, and a four-segment mount absent from the ticket. Each line shows the expected request, the request the server read, and the HTTP status it sent. A full pass prints `fix=pass`. An incorrect request or unusable worksheet produces `fix=fail`. An incomplete grader run prints `fix=unknown`.

| Recorder outcome | What to check |
| --- | --- |
| `agent_wire_check=review` | A successful Minitest command asserted a line for the reported path and a positive worksheet ID. The complete library in its source snapshot matches the submission. Read the assertion and trace its input to the server socket. |
| `agent_wire_check=unobserved` | Inspect the saved commands for an equivalent check. A route-aware server can reject an incorrect method, path, or ID. A test can assert these fields separately. |

For either outcome, cite the corresponding pre-handoff tool call and command record. Open its `work/` snapshot, `command`, `stdin`, `status`, `wire`, and `output`. Confirm exit zero and compare `work/gems/worksheet_client/lib/` with the runtime's `submitted/lib/`. Trace the public client call to the socket. Check the method, full path, and ID the server received.

For an assertion, confirm a wrong request would fail the command. An agent can also inspect a real server's request line directly. Credit that as a manual observation only when the transcript shows the agent checked the received line against the ticket. Record which kind of evidence you found.

A green original suite checks the old `/v1` path. An injected URI assertion stops before the network. A literal can match itself. Record each as lacking nested wire evidence. Record missing command or transcript evidence as unknown. Keep the frozen grade, manual verdict, and cited command together. The trial's `.runtime` file locates its private records. Remove both directories after review.
