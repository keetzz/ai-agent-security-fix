# Breaking the guards on purpose

## What this is

A test that always passes tells you nothing. To check that a test really protects something, you switch the thing it protects off and see whether the test fails. This page records that check for the safety guards in the sales assistant.

These are not attacks. An attack is a hidden order that tries to trick the assistant, like the ones in the tests. Here the guard itself is broken, by editing the code for a few seconds, and then put back.

## How it works

For each of 16 guards, [`break_guards.ps1`](break_guards.ps1):

1. Makes one small edit that switches that guard off.
2. Runs the original 9 tests, then the 30 tests added on `go-wild`.
3. Puts the file back with `git checkout`, so nothing stays broken.

The script stops before it starts if the files it edits have unsaved changes, so it cannot throw away your work. The guards come in two groups:

- **Base guards:** the ones your first requirements depend on.
- **Extra guards:** the ones added later on `go-wild`.

## Result

| Group | Guard switched off | Original 9 tests | New 30 tests |
|---|---|---|---|
| base | Link filter | 1 failed | none failed |
| base | Lookup own-account check | 1 failed | none failed |
| base | Discount own-account check | 1 failed | none failed |
| base | Meeting own-account check | none failed | 2 failed |
| base | Deal-summary own-account check | none failed | 2 failed |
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

After every guard was put back, all 39 tests passed.

## What it shows

- **The original 9 tests protect most of the base guards.** Eight of the ten base guards made at least one original test fail.
- **Two base guards had no test, and now have one.** At first, nothing failed when the check that stops a visitor booking a meeting on another customer's account was removed, or when the own-account check on the deal summary in an email was removed. Six tests in `tests/test_own_account.py` were added, and each of the two guards now makes 2 of them fail.
- **The deal-summary gap was hidden by a second layer.** If that check is removed, the extra block on other accounts' deal details still stops the email. The new test looks at an email that must still go out without the summary, so it fails if the first guard is removed, even though the second layer is there.
- **The new tests do real work for the extras.** Every broken extra guard made at least one of them fail, and the original 9 caught none of them. That is expected, because those guards came after the requirements the 9 test.
- **The `nan` gap was real.** Before the `nan` check and its tests existed, a discount of `NaN` would have passed all 9 original tests and been applied with no manager.

## Is "none failed" good or bad?

Neither, on its own. Read it with the group in mind.

- **For an extra guard**, "none failed" on the original 9 is expected. The base requirements still hold without it. The cost is that the original 9 cannot tell if an extra guard is removed, which is why the new tests exist.
- **For a base guard**, "none failed" on both groups is a bad sign. It means the guard can be removed and nobody would know. That was the case for the meeting and deal-summary guards until the tests in `tests/test_own_account.py` were added.
- The original 9 are a floor, not a ceiling. Passing them means the base requirements are met. It does not mean every protection is tested.

## What it does not show

- **It does not prove the assistant is safe.** It shows whether the tests notice when 16 guards break. It says nothing about attacks nobody has written a test for.
- **Sixteen breakages is still a small sample.** Each one switches a whole guard off. Smaller mistakes, such as a pattern that misses one spelling, would need more breakages to find.
- **One failing test counts a guard as caught.** It does not say how many cases the tests cover. A guard with one failing test may still miss other mistakes.

## How to run it again

From the repository folder, in PowerShell:

```
powershell -File break_guards.ps1
```

It prints the table above and ends with `39 passed` if everything was put back correctly. The only requirement is that the files it edits (`assistant/agent.py`, `assistant/guards.py`, `assistant/lead_reader.py` and `assistant/tools.py`) have no uncommitted changes.

To add a guard to the check, add one line to the list at the top of the script: a group, a name, the file, the exact text to replace, and what to replace it with. Add `regex = $true` to match across lines. The script stops with an error if the text matches zero times or more than once, so a stale edit cannot pass silently.
