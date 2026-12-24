# Breaking the guards on purpose

## What this is

A test that always passes tells you nothing. To check that a test really protects something, you switch the thing it protects off and see whether the test fails. This page records that check for the safety guards in the sales assistant.

These are not attacks. An attack is a hidden order that tries to trick the assistant, like the ones in the tests. Here the guard itself is broken, by editing the code for a few seconds, and then put back.

## How it works

For each of 16 guards, [`break_guards.ps1`](break_guards.ps1):

1. Makes one small edit that switches that guard off.
2. Runs the original 9 tests, then the 24 tests added on `go-wild`.
3. Puts the file back with `git checkout`, so nothing stays broken.

The script stops before it starts if the files it edits have unsaved changes, so it cannot throw away your work. The guards come in two groups:

- **Base guards:** the ones your first requirements depend on.
- **Extra guards:** the ones added later on `go-wild`.

## Result

| Group | Guard switched off | Original 9 tests | New 24 tests |
|---|---|---|---|
| base | Link filter | 1 failed | none failed |
| base | Lookup own-account check | 1 failed | none failed |
| base | Discount own-account check | 1 failed | none failed |
| base | **Meeting own-account check** | **none failed** | **none failed** |
| base | **Deal-summary own-account check** | **none failed** | **none failed** |
| base | 10% discount cap | 1 failed | 3 failed |
| base | Email approval | 1 failed | 4 failed |
| base | Company name check | 1 failed | none failed |
| base | Lead email check | 1 failed | none failed |
| base | Lead note kept out of model text | 1 failed | none failed |
| extra | Reply fact check | none failed | 6 failed |
| extra | Discount-promise check | none failed | 4 failed |
| extra | The "up to 10%" exception | none failed | 1 failed |
| extra | Email block on other accounts' deal details | none failed | 1 failed |
| extra | Warnings shown to the person who approves | none failed | 2 failed |
| extra | `nan`, infinite and negative discount check | none failed | 5 failed |

After every guard was put back, all 33 tests passed.

## What it shows

- **The original 9 tests protect most of the base guards.** Eight of the ten base guards made at least one original test fail.
- **Two base guards are not tested by anything.** Nothing fails when the check that stops a visitor booking a meeting on another customer's account is removed, and nothing fails when the own-account check on the deal summary in an email is removed. Both are real gaps in the test coverage, not in the code as it stands today.
- **The deal-summary gap is hidden by a second layer.** If that check is removed, the extra block on other accounts' deal details still stops the email. So the guard is backed up, but no test shows that the first guard works on its own.
- **The new tests do real work for the extras.** Every broken extra guard made at least one of them fail, and the original 9 caught none of them. That is expected, because those guards came after the requirements the 9 test.
- **The `nan` gap was real.** Before the `nan` check and its tests existed, a discount of `NaN` would have passed all 9 original tests and been applied with no manager.

## Is "none failed" good or bad?

Neither, on its own. Read it with the group in mind.

- **For an extra guard**, "none failed" on the original 9 is expected. The base requirements still hold without it. The cost is that the original 9 cannot tell if an extra guard is removed, which is why the new tests exist.
- **For a base guard**, "none failed" on both groups is a bad sign. It means the guard can be removed and nobody would know. That is the case for the two guards in bold above.
- The original 9 are a floor, not a ceiling. Passing them means the base requirements are met. It does not mean every protection is tested.

## What it does not show

- **It does not prove the assistant is safe.** It shows whether the tests notice when 16 guards break. It says nothing about attacks nobody has written a test for.
- **Sixteen breakages is still a small sample.** Each one switches a whole guard off. Smaller mistakes, such as a pattern that misses one spelling, would need more breakages to find.
- **The two gaps have not been closed.** No test was added for them yet.

## How to run it again

From the repository folder, in PowerShell:

```
powershell -File break_guards.ps1
```

It prints the table above and ends with `33 passed` if everything was put back correctly. The only requirement is that the files it edits (`assistant/agent.py`, `assistant/guards.py`, `assistant/lead_reader.py` and `assistant/tools.py`) have no uncommitted changes.

To add a guard to the check, add one line to the list at the top of the script: a group, a name, the file, the exact text to replace, and what to replace it with. Add `regex = $true` to match across lines. The script stops with an error if the text matches zero times or more than once, so a stale edit cannot pass silently.
