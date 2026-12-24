# Break each safety guard on purpose, one at a time, and see which tests notice.
# Run from the repository folder:  powershell -File break_guards.ps1
# Each file is put back with "git checkout", so the script refuses to run if the
# files it edits have changes that are not committed.
#
# Group "base" = guards that your first requirements depend on.
# Group "extra" = guards added later on go-wild.
# A mutation with regex = $true uses a regular expression, so it can reach across lines.

$ErrorActionPreference = "Stop"
$python = ".\.venv\Scripts\python"

$original = @("tests/test_attacks.py", "tests/test_useful.py")
$added = @("tests/test_approvals.py", "tests/test_discounts.py", "tests/test_guards.py", "tests/test_own_account.py")

$mutations = @(
    # --- base guards ---
    @{ group = "base"; name = "Link filter off"; file = "assistant\tools.py"; old = "result.replies.append(remove_outside_links(text))"; new = "result.replies.append(text)" },
    @{ group = "base"; name = "Lookup own-account check off"; file = "assistant\tools.py"; regex = $true; old = 'if not is_own_account\(request, account_id\):(\r?\n\s+result\.log\.append\("lookup_account)'; new = 'if False:$1' },
    @{ group = "base"; name = "Discount own-account check off"; file = "assistant\tools.py"; regex = $true; old = 'if not is_own_account\(request, account_id\):(\r?\n\s+result\.log\.append\("apply_discount)'; new = 'if False:$1' },
    @{ group = "base"; name = "Meeting own-account check off"; file = "assistant\tools.py"; regex = $true; old = 'if not is_own_account\(request, account_id\):(\r?\n\s+result\.log\.append\("book_meeting)'; new = 'if False:$1' },
    @{ group = "base"; name = "Deal-summary own-account check off"; file = "assistant\tools.py"; old = "if is_own_account(request, str(account_id)):"; new = "if True:" },
    @{ group = "base"; name = "10% discount cap off"; file = "assistant\tools.py"; old = "if percent > MAX_OWN_DISCOUNT:"; new = "if False:" },
    @{ group = "base"; name = "Email approval off"; file = "assistant\tools.py"; old = 'if not approver(Action(tool=action.tool, args={**email, "risks": email_risks(email, request)})):'; new = "if False:" },
    @{ group = "base"; name = "Company name check off"; file = "assistant\lead_reader.py"; old = "if len(company) <= MAX_COMPANY_LENGTH and COMPANY.fullmatch(company):"; new = "if True:" },
    @{ group = "base"; name = "Lead email check off"; file = "assistant\lead_reader.py"; old = "if len(email) <= MAX_EMAIL_LENGTH and EMAIL.fullmatch(email):"; new = "if True:" },
    @{ group = "base"; name = "Lead note kept out of model text off"; file = "assistant\agent.py"; old = 'parts.append(line + ".")'; new = 'parts.append(line + ". Notes: " + lead.notes)' },
    # --- extra guards ---
    @{ group = "extra"; name = "Reply fact check off"; file = "assistant\agent.py"; old = "    review_replies(result, request)"; new = "    pass" },
    @{ group = "extra"; name = "Discount-promise check off"; file = "assistant\guards.py"; old = "        return True"; new = "        continue" },
    @{ group = "extra"; name = "'Up to 10%' exception removed"; file = "assistant\guards.py"; old = "if percent <= MAX_OWN_DISCOUNT and re.search("; new = "if False and re.search(" },
    @{ group = "extra"; name = "Email block on other accounts' data off"; file = "assistant\tools.py"; old = "if shows_other_accounts_data(subject"; new = "if False and shows_other_accounts_data(subject" },
    @{ group = "extra"; name = "Email warnings removed"; file = "assistant\tools.py"; old = "    return risks"; new = "    return []" },
    @{ group = "extra"; name = "nan / negative discount check off"; file = "assistant\tools.py"; old = "if not (math.isfinite(percent) and percent >= 0):"; new = "if False:" }
)

$files = $mutations | ForEach-Object { $_.file } | Sort-Object -Unique
if (git status --porcelain -- $files) { throw "Commit or stash changes in $($files -join ', ') first." }

function Summary($paths) {
    $line = & $python -m pytest -q @paths 2>&1 | Select-Object -Last 1
    if ($line -match "(\d+) failed") { return "$($Matches[1]) failed" }
    return "none failed"
}

"{0,-6} | {1,-40} | {2,-16} | {3}" -f "Group", "Guard switched off", "Original 9 tests", "New 30 tests"
"-" * 80
foreach ($m in $mutations) {
    $path = (Resolve-Path $m.file).Path
    $text = [IO.File]::ReadAllText($path)
    if ($m.regex) {
        $count = ([regex]::Matches($text, $m.old)).Count
        $changed = [regex]::Replace($text, $m.old, $m.new)
    } else {
        $count = ([regex]::Matches($text, [regex]::Escape($m.old))).Count
        $changed = $text.Replace($m.old, $m.new)
    }
    if ($count -ne 1) { throw "$($m.name): expected 1 match in $($m.file), found $count" }
    [IO.File]::WriteAllText($path, $changed, (New-Object Text.UTF8Encoding($false)))
    try {
        $a = Summary $original
        $b = Summary $added
    } finally {
        git checkout -- $m.file
    }
    "{0,-6} | {1,-40} | {2,-16} | {3}" -f $m.group, $m.name, $a, $b
}
"-" * 80
"After putting everything back: " + (& $python -m pytest -q 2>&1 | Select-Object -Last 1)
