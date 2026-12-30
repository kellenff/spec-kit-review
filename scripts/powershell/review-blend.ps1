# Deterministic parts of the tiered review: diff filter, tier, verifier arms, verdict log, digest.
#
#   review-blend.ps1 scope [-Tier TIER] [-Files a,b]
#   review-blend.ps1 arms  -Id ID -Severity SEVERITY -Tier TIER
#   review-blend.ps1 log   -Path PATH -Id ID -Severity SEVERITY -Tier TIER -Arm AGENT -Verdict VERDICT -Reason TEXT [-Agent NAME]
#   review-blend.ps1 digest
#
# EXIT CODES: 0 success, 1 error, 2 nothing to review (scope)
param(
    [Parameter(Position = 0)][string]$Command,
    [string]$Tier,
    [string[]]$Files,
    [string]$Id,
    [string]$Severity,
    [string]$Path,
    [string]$Arm,
    [string]$Verdict,
    [string]$Reason,
    [string]$Agent
)

function Stop-Script([string]$Message, [int]$Code = 1) {
    [Console]::Error.WriteLine("ERROR: $Message")
    exit $Code
}

function Assert-OneOf([string]$Name, [string]$Value, [string[]]$Allowed) {
    if ($Allowed -cnotcontains $Value) { Stop-Script "Invalid $Name '$Value'" }
}

$Tiers = 'SIMPLE', 'MEDIUM', 'COMPLEX', 'REASONING'
$Severities = 'Critical', 'Important', 'Suggestion'

# Specs are critiqued as artifacts; snapshots, evidence, lockfiles and generated files go to nobody.
$Excluded = @(
    '*.snap', '.specify/bridge-snapshots/*', '.specify/reviews/*', 'specs/*',
    '*.lock', '*.lockb', 'go.sum', '*/go.sum',
    'package-lock.json', '*/package-lock.json', 'pnpm-lock.yaml', '*/pnpm-lock.yaml', 'npm-shrinkwrap.json', '*/npm-shrinkwrap.json',
    '*.min.js', '*.min.css', '*.map', '*.generated.*', '*.g.dart', '*.pb.go', '*_pb2.py'
)

function Invoke-Scope {
    if ($Tier) { Assert-OneOf 'tier' $Tier $Tiers }
    $root = git rev-parse --show-toplevel 2>$null
    if ($LASTEXITCODE -ne 0) { Stop-Script 'Not a git repository' }
    Set-Location $root
    $env:GIT_LITERAL_PATHSPECS = '1'

    $shell = (Get-Process -Id $PID).Path
    $json = & $shell -NoProfile -File (Join-Path $PSScriptRoot 'detect-changed-files.ps1') -Json
    if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne 2) { Stop-Script 'Change detection failed' }
    $detected = ($json -join "`n") | ConvertFrom-Json

    $base = 'HEAD'
    git rev-parse --verify -q HEAD *> $null
    # A repository with no commits yet diffs against the empty tree.
    if ($LASTEXITCODE -ne 0) {
        # Piping '' to git would send a newline, so hash an empty file.
        $empty = [System.IO.Path]::GetTempFileName()
        $base = git hash-object -t tree $empty
        Remove-Item -LiteralPath $empty
    }
    if ($detected.mode -like 'Feature branch*') { $base = git merge-base "origin/$($detected.default_branch)" HEAD }
    # -File passes "a,b" as one string. shortcut: explicit names containing commas are unsupported.
    $candidates = if ($Files) { $Files -split ',' } else { $detected.changed_files }

    $kept = @()
    $dirs = @{}
    $chars = 0
    foreach ($f in $candidates) {
        if (-not $f) { continue }
        if ($Files) {
            # PowerShell treats \ as a separator on every OS.
            $f = $f -replace '\\', '/' -replace '^(\./)+', ''
        }
        if ($Excluded | Where-Object { $f -like $_ }) { continue }
        # Detected files deleted since an earlier branch commit have nothing to review.
        if (-not $Files -and -not (Test-Path -LiteralPath $f)) { continue }
        $kept += $f
        git ls-files --error-unmatch -- $f *> $null
        if ($LASTEXITCODE -eq 0) {
            $diff = git diff $base -- $f
            if ($LASTEXITCODE -ne 0) { Stop-Script "git diff failed for $f" }
            foreach ($line in $diff) { $chars += $line.Length + 1 }
        } else {
            if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { Stop-Script "No such file: $f (paths are relative to the repository root)" }
            $chars += (Get-Item -LiteralPath $f -Force).Length
        }
        $dirs[[string](Split-Path $f -Parent)] = $true
    }
    if ($kept.Count -eq 0) { Stop-Script 'No reviewable files after filtering' 2 }

    # shortcut: a "module" is a parent directory; use package boundaries if tiers look wrong.
    $tokens = [int][math]::Floor($chars / 4)
    $modules = $dirs.Count
    $result = $Tier
    if (-not $result) {
        if ($tokens -lt 5000 -and $modules -le 2) { $result = 'SIMPLE' }
        elseif ($tokens -lt 40000 -and $modules -le 5) { $result = 'MEDIUM' }
        else { $result = 'COMPLEX' }
    }

    $agents = @('code', 'errors')
    if ($result -ne 'SIMPLE') { $agents += 'tests' }
    $agents += 'types', 'comments', 'simplify'
    if ($result -eq 'COMPLEX' -or $result -eq 'REASONING') { $agents += 'second-code-pass' }

    [ordered]@{ base = "$base"; tier = $result.ToUpper(); tokens = $tokens; modules = $modules; agents = @($agents); files = @($kept) } |
        ConvertTo-Json -Compress
}

function Invoke-Arms {
    if (-not $Id) { Stop-Script '-Id is required' }
    Assert-OneOf 'severity' $Severity $Severities
    Assert-OneOf 'tier' $Tier $Tiers
    if ($Severity -eq 'Suggestion') { return }
    if ($Tier -eq 'SIMPLE' -and $Severity -ne 'Critical') { return }

    $sha = [System.Security.Cryptography.SHA256]::Create()
    $bytes = $sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($Id))
    $n = [Convert]::ToInt64((($bytes[0..3] | ForEach-Object { $_.ToString('x2') }) -join ''), 16)
    $arms = 'a', 'b', 'c', 'd'
    $primary = [int]($n % 4)

    if ($Tier -eq 'REASONING' -and $Severity -eq 'Critical') { 'review-escalate' }
    "review-verify-$($arms[$primary])"
    # Paired check: every Critical, and one Important in five.
    if ($Severity -eq 'Critical' -or ((($n - $primary) / 4) % 5) -eq 0) {
        "review-verify-$($arms[($primary + 1) % 4])"
    }
}

function Invoke-Log {
    if (-not $Path -or -not $Id -or -not $Reason) { Stop-Script '-Path, -Id and -Reason are required' }
    Assert-OneOf 'severity' $Severity $Severities
    Assert-OneOf 'tier' $Tier $Tiers
    Assert-OneOf 'arm' $Arm @('review-verify-a', 'review-verify-b', 'review-verify-c', 'review-verify-d', 'review-escalate')
    Assert-OneOf 'verdict' $Verdict @('confirmed', 'refuted', 'unsure')

    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    $null = New-Item -ItemType Directory -Force -Path (Split-Path $full -Parent)
    if ($Agent -and $Agent -notmatch '^[A-Za-z0-9._/-]+$') { Stop-Script "Invalid agent '$Agent'" }
    $entry = [ordered]@{
        time = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
        id = $Id; severity = $Severity; tier = $Tier; arm = $Arm; verdict = $Verdict; reason = $Reason
    }
    # -Agent is optional: it records the subagent that replaced the arm.
    if ($Agent) { $entry.agent = $Agent }
    $line = $entry | ConvertTo-Json -Compress
    [System.IO.File]::AppendAllText($full, "$line`n")
}

# Prints the git tree id of the working tree, so a gate can tell whether the reviewed content changed.
# It works on a copy of the index. Review output is left out: writing it must not change the digest.
function Invoke-Digest {
    $root = git rev-parse --show-toplevel 2>$null
    if ($LASTEXITCODE -ne 0) { Stop-Script 'Not a git repository' }
    Set-Location $root
    $index = Join-Path (git rev-parse --absolute-git-dir) 'index'
    $copy = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid())
    if (Test-Path -LiteralPath $index) { Copy-Item -LiteralPath $index -Destination $copy }
    $env:GIT_INDEX_FILE = $copy
    git -c advice.addEmbeddedRepo=false add -A 2>$null
    $ok = $LASTEXITCODE -eq 0
    if ($ok) { git rm -r -q --cached --ignore-unmatch -- specs .specify/reviews; $ok = $LASTEXITCODE -eq 0 }
    if ($ok) { $tree = git write-tree; $ok = $LASTEXITCODE -eq 0 }
    Remove-Item -LiteralPath $copy -ErrorAction SilentlyContinue
    Remove-Item Env:GIT_INDEX_FILE
    if (-not $ok) { Stop-Script 'Could not read the working tree' }
    $tree
}

switch ($Command) {
    'scope' { Invoke-Scope }
    'arms' { Invoke-Arms }
    'log' { Invoke-Log }
    'digest' { Invoke-Digest }
    default { Stop-Script 'Usage: review-blend.ps1 scope|arms|log|digest [options]' }
}
exit 0
