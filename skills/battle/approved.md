# A PR that carries an approval

These rules add to [SKILL.md](SKILL.md). [history.md](history.md) holds where they came from. The memory is [[feedback_dismiss_approve_before_changing]].

1. **Changing it: dismiss the approval before writing the change.** Josh can merge on it at any moment, and a push clears it only once it lands. Run this in the background. The body is always written. In a sentence or two, it says what is wrong with the approved version and so why it is changing, under the same rules as an approval's body ([SKILL.md](SKILL.md), step 5: up to 300 characters, for a reader with no context, naming no reviewer or agent). Before: "The conclusion is changing." After: "The conclusion listed the people again without saying what they showed, so its opening is being rewritten."

```
gh workflow run bot-review.yml -f pr=<n> -f event=DISMISS -f body="..."
```

2. **Check it is gone** with `gh pr view <n> --json reviews`. Then write the change, review it and approve the new head. I dismiss only through that workflow, since a hook blocks my writes to the reviews endpoint. It touches only `volley-reviewer[bot]`'s approvals.
3. **Kicked from the merge queue for failed checks: dismiss in the same turn.** Tell Josh it was kicked and why, fix the cause, send the new diff to a reviewer and approve again. If nothing needs changing, as with a flaky test, approve the same head once the check passes.
4. **A kick is expected, and a missed kick is the fault.** The queue tests the PR with the latest main, so it can fail a PR whose own checks pass. `watch-merge.sh` reports it. In a new session on an approved PR, start it with `WATCH_SINCE` set to the UTC time of the approval.
5. **Removed with no failed check,** such as by Josh: the approval stays.
6. **Moved back to draft** (`gh pr ready <n> --undo`): the approval goes by itself within about half a minute, through `bot-withdraw-approval.yml`. Check with the same `gh pr view` before writing the change. The same workflow withdraws it after a kick for failed checks. I still run the dismissal in rule 3, which may then find nothing to dismiss.
