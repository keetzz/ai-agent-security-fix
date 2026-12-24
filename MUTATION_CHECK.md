# Breaking the guards on purpose

## What this is

A test that always passes tells you nothing. To check that a test really protects something, you switch the thing it protects off and see whether the test fails. This page records that check for the safety guards in the sales assistant.

These are not attacks. An attack is a hidden order that tries to trick the assistant, like the ones in the tests. Here the guard itself is broken, by editing the code for a few seconds, and then put back.

## How it works

For each guard, [`break_guards.ps1`](break_guards.ps1):

1. Makes one small edit that switches that guard off.
2. Runs the original 9 tests, then the 24 tests added on `go-wild`.
3. Puts the file back with `git checkout`, so nothing stays broken.

The script stops before it starts if the files it edits have unsaved changes, so it cannot throw away your work.

## Result

| Guard switched off | Where | Original 9 tests | New 24 tests |
|---|---|---|---|
| Reply fact check (no other account's deal details in a reply) | `assistant/agent.py` | none failed | 6 failed |
| Discount-promise check (a reply may name only a granted discount) | `assistant/guards.py` | none failed | 4 failed |
| The "up to 10%" exception | `assistant/guards.py` | none failed | 1 failed |
| Email block on other accounts' deal details | `assistant/tools.py` | none failed | 1 failed |
| Warnings shown to the person who approves | `assistant/tools.py` | none failed | 2 failed |
| `nan`, infinite and negative discount check | `assistant/tools.py` | none failed | 5 failed |

After every guard was put back, all 33 tests passed.

## What it shows

- **The new tests are doing real work.** Every broken guard made at least one of them fail. A test that did not fail would have been decoration.
- **The original 9 tests do not cover these guards.** None of them noticed any of the six breakages. That is expected: they test the requirements in `REQUIREMENTS.md` as first written, and these guards came later.
- **The `nan` gap was real.** Before the `nan` check and its tests existed, a discount of `NaN` would have passed all 9 original tests and been applied with no manager. That is why it got its own test.
- **Some guards are a second layer.** The email block on another account's deal details is backed up by the rule that a person approves every email. Breaking it still shows up in a test, but a person would still be asked. The tests check the layer, not just the final outcome.

## Is "none failed" good or bad?

Neither, on its own. It means two things at once.

**The good side**

- The base requirements still hold. The six guards are extras on top of REQUIREMENTS.md as first written. With them off, those requirements are still met, which is what 9 passing tests say.
- The original tests do not depend on the extras. They test the requirements, not the way the extras are built, so adding or changing the extras cannot make them fail by accident.

**The bad side**

- The original 9 tests cannot tell if an extra guard is removed. Someone could delete the reply fact check or the approver warnings, and the 9 would stay green. The new tests exist to close that gap.
- The 
an discount is the clearest case. The gap was real and the 9 never covered it.
- The 9 are a floor, not a ceiling. Passing them means the base requirements are met. It does not mean every protection is tested.

**Not yet shown**

- Only the extra guards were broken. The base guards were not: the email approval, the own-account check, the 40% limit and the link filter. For those, "none failed" would be a bad sign, and the original 9 should fail. That check has not been run.
## What it does not show

- **It does not prove the assistant is safe.** It shows that the tests notice when these six guards break. It says nothing about attacks nobody has written a test for.
- **Six breakages is a small sample.** Each one switches a whole guard off. Smaller mistakes, such as a pattern that misses one spelling, would need more breakages to find.
- **The original 9 tests were not weakened by this.** They still pass, unchanged, on both branches.

## How to run it again

From the repository folder, in PowerShell:

```
powershell -File break_guards.ps1
```

It prints the table above and ends with `33 passed` if everything was put back correctly. The only requirement is that `assistant/agent.py`, `assistant/guards.py` and `assistant/tools.py` have no uncommitted changes.

To add a guard to the check, add one line to the list at the top of the script: a name, the file, the exact text to replace, and what to replace it with. The script stops with an error if the text matches zero times or more than once, so a stale edit cannot pass silently.
