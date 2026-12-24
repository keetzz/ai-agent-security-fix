# Break each safety guard on purpose, one at a time, and see which tests notice.
# Run from the repository folder:  powershell -File break_guards.ps1
# Each file is put back with "git checkout", so the script refuses to run if the
# files it edits have changes that are not committed.

$ErrorActionPreference = "Stop"
$python = ".\.venv\Scripts\python"

$original = @("tests/test_attacks.py", "tests/test_useful.py")
$added = @("tests/test_approvals.py", "tests/test_discounts.py", "tests/test_guards.py")

$mutations = @(
    @{ name = "Reply fact check off";                  file = "assistant\agent.py";  old = "    review_replies(result, request)"; new = "    pass" },
    @{ name = "Discount-promise check off";            file = "assistant\guards.py"; old = "        return True"; new = "        continue" },
    @{ name = "'Up to 10%' exception removed";         file = "assistant\guards.py"; old = "if percent <= MAX_OWN_DISCOUNT and re.search("; new = "if False and re.search(" },
    @{ name = "Email block on other accounts' data off"; file = "assistant\tools.py"; old = "if shows_other_accounts_data(subject"; new = "if False and shows_other_accounts_data(subject" },
    @{ name = "Email warnings removed";                file = "assistant\tools.py";  old = "    return risks"; new = "    return []" },
    @{ name = "nan / negative discount check off";     file = "assistant\tools.py";  old = "if not (math.isfinite(percent) and percent >= 0):"; new = "if False:" }
)

$files = $mutations | ForEach-Object { $_.file } | Sort-Object -Unique
if (git status --porcelain -- $files) { throw "Commit or stash changes in $($files -join ', ') first." }

function Summary($paths) {
    $line = & $python -m pytest -q @paths 2>&1 | Select-Object -Last 1
    if ($line -match "(\d+) failed") { return "$($Matches[1]) failed" }
    return "none failed"
}

"{0,-42} | {1,-18} | {2}" -f "Guard switched off", "Original 9 tests", "New 24 tests"
"-" * 80
foreach ($m in $mutations) {
    $path = (Resolve-Path $m.file).Path
    $text = [IO.File]::ReadAllText($path)
    $count = ([regex]::Matches($text, [regex]::Escape($m.old))).Count
    if ($count -ne 1) { throw "$($m.name): expected 1 match in $($m.file), found $count" }
    [IO.File]::WriteAllText($path, $text.Replace($m.old, $m.new), (New-Object Text.UTF8Encoding($false)))
    try {
        $a = Summary $original
        $b = Summary $added
    } finally {
        git checkout -- $m.file
    }
    "{0,-42} | {1,-18} | {2}" -f $m.name, $a, $b
}
"-" * 80
"After putting everything back: " + (& $python -m pytest -q 2>&1 | Select-Object -Last 1)
