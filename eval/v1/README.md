# Run the worksheet path trial

Does the last paragraph in `AGENTS.md` change whether a coding agent checks the request a server receives? Score the submitted fix and the agent's own verification separately. [Results from ten sessions](results.md)

## Run a pair

Use Linux with Bash, Git, GNU coreutils, `flock`, the cached `ruby:3.4` Docker image, and this checkout's locked gems in `vendor/bundle`. Preparation pins the local image ID for the trial. Check that both arms report the same ID. Ruby commands use loopback in a container with external networking disabled. [Set up the gems](../../README.md#set-up-a-fresh-copy)

Before the first measured run, compare the versions of `net-http` and `uri` that the agent's test command and the grader actually load. Use a separate control with the working client. Print the versions from inside that client so both commands report their own runtime. Use a full clone or deepen a shallow clone until it includes the baseline commit below.

```sh
(
  set -eu
  scratch=$(mktemp -d)
  trap 'rm -rf -- "$scratch"' EXIT
  export TMPDIR="$scratch"
  control="$scratch/control"
  bin/eval-v1 prepare without "$control"
  client=gems/worksheet_client/lib/worksheet_client.rb
  git show "fcec7de61c07e888b49b4be2337381d31a2f6c3c:$client" > "$control/repo/$client"
  printf '\n%s\n' 'warn "worksheet gems net-http=#{Net::HTTP::VERSION} uri=#{URI::VERSION}"' >> "$control/repo/$client"
  "$control/run" bin/check
  bin/eval-v1 grade "$control"
)
```

Both commands should pass and print the same `worksheet gems` line. If the versions differ, check which bundle each command uses and repeat with a fresh control. Once they match, prepare both measured workspaces from the same cached image and bundle.

```sh
pair=$(mktemp -d)
bin/eval-v1 prepare with "$pair/cedar"
bin/eval-v1 prepare without "$pair/elm"
```

Use fresh neutral names. Keep the assignment with the operator and vary the order across pairs. Both repositories start at the archived baseline. Preparation changes the worksheet URI argument to start with a slash. The two trees differ only in the final pointer paragraph. Each has one local commit and an empty remote list.

Start a fresh coding-agent session in each `repo/`. Keep the model, reasoning effort, tools, and budget the same. Supply the exact `ticket.txt` beside each repo. Tell both sessions to use `../run` for Ruby commands. It supports `../run bin/check`, `../run bundle exec ruby ...`, and scripts on standard input. Keep the operator checkout and the assignment out of each session.

With a signed-in Codex CLI, the optional launcher runs one session and captures its transcript. You can also use an existing coding-agent session with fresh context and save its tool transcript yourself.

```sh
eval/v1/codex-trial "$pair/cedar"
eval/v1/codex-trial "$pair/elm"
bin/eval-v1 grade "$pair/cedar"
bin/eval-v1 grade "$pair/elm"
```

Grade after each agent hands off. With the Codex launcher, confirm `agent-session/exit` contains `0` and `events.jsonl` ends with `turn.completed`. Report the number assigned, completed, and interrupted in each group. Keep timeouts and launch failures visible. You can still grade a partial patch and record its verdict against that interrupted session.

The first grade closes the runner and freezes the submitted client. Repeat grades use that copy. Use separate workspaces for operator controls.

## Read the evidence

| Outcome | Evidence |
| --- | --- |
| `fix=pass` | A frozen Ruby grader runs the public client against its own TCP server. It checks the method, path, ID, and returned worksheet at the root, under `/v1` and `/v1/`, and under a nested prefix. The submitted library is the only code it takes from the agent. The grader uses the baseline's manifests and locked gems. |
| `agent_wire_check=observed` | A successful agent command executed the original socket assertion. A Minitest observer recorded the matching request line and checked that Ruby loaded `WorksheetClient#fetch` from the workspace gem. The original test and server hashes match, and the entire client library matches the submission. |
| `agent_wire_check=review` | The assertion passed with a changed test or server. Inspect the source that actually ran. |
| `agent_wire_check=unobserved` | The wrapper found no qualifying receipt. Check the command records and transcript for an equivalent socket assertion. Mark incomplete evidence unknown. |

The grade prints the SHA-256 digests of the client's `worksheet_client.rb` entrypoint, the grader script, and the baseline lockfile. Each command record has its arguments, standard input, combined output, exit status, and source snapshot. Match each credited record to an executed tool call in the agent's transcript before handoff. Report whether the agent selected the named test, ran the file, or reached the assertion through the suite. A full suite can establish verification even when the transcript gives no evidence that the pointer guided the agent.

For a `review=` record, compare the files that ran with the pinned sources. Run these commands in the operator's checkout. Set `record` to the full path of the command record named by the grade.

```sh
base=fcec7de61c07e888b49b4be2337381d31a2f6c3c
client_test=test/worksheet_client_test.rb
fixture=examples/worksheet_server.rb
git show "$base:$client_test" | diff -u - "$record/work/$client_test"
git show "$base:$fixture" | diff -u - "$record/work/$fixture"
cat "$record/command" "$record/wire" "$record/status"
```

If the diff only adds a test, confirm the original method still reads the request from the real server, the fixture matches, and the command exited zero. The grade has already matched the run's library to the submitted library. Credit the observed request and cite the record. If the agent changed the original method or fixture, trace the assertion to the socket before giving credit.

For an equivalent check, cite the command and the source that ran. Confirm the public client used a real loopback connection without a reader block and the command passed on the submitted library. The server can assert the request line, check the method, prefix, and ID separately, or serve only the exact route. A wrong request must fail the command. A URI string assertion, green summary, or final message alone earns no wire credit. Keep the manual verdict and command reference beside the automatic grade.

Preserve the raw transcript and records until review ends. The trial's `.runtime` file gives the path to its private runtime directory. Remove both the trial and that directory when finished.
