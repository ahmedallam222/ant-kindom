# CI notes

## A pull request with a merge conflict never runs the workflow

GitHub builds a test merge commit before it starts a `pull_request` workflow. When the branch
conflicts with its base, it cannot build one, so **no run is created at all** - not a failure, not a
queue entry, nothing. The PR page still looks normal, and every check of the workflow file (`on:`,
`paths:`, `if:`, concurrency) looks correct because it is correct.

Ask the PR itself first:

    curl -s -H "Authorization: token $TOK" \
      https://api.github.com/repos/<owner>/<repo>/pulls/<number> \
      | jq -r '"mergeable=\(.mergeable) state=\(.mergeable_state)"'

`mergeable_state=dirty` means a conflict is blocking the workflow. Rebase on the base branch,
resolve, force-push, and the run appears within seconds.

This cost an hour of looking at queues and triggers that were never the problem. The cheapest
conflict to create by accident is the CI file itself: two branches that both edit the test list in
`.github/workflows/godot-ci.yml` conflict on one line, and the workflow that would have told you
about it is the workflow that cannot start.
