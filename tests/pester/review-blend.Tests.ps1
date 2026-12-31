BeforeAll {
    $script:Blend = Join-Path $PSScriptRoot '../../scripts/powershell/review-blend.ps1'
    $script:Shell = (Get-Process -Id $PID).Path
    function Invoke-Blend { & $script:Shell -NoProfile -File $script:Blend @args 2>$null }
}

Describe 'review-blend' {
    BeforeEach {
        $script:Dir = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid())
        $null = New-Item -ItemType Directory -Path $script:Dir
        Push-Location $script:Dir
        git init --quiet -b main
        git config user.email test@example.com
        git config user.name Test
        git commit --quiet --allow-empty -m init
    }
    AfterEach {
        Pop-Location
        Remove-Item -Recurse -Force $script:Dir
    }

    It 'filters lockfiles and tiers a small change as SIMPLE' {
        'code' | Set-Content a.js
        'x' | Set-Content yarn.lock
        git add .
        $out = Invoke-Blend scope | ConvertFrom-Json
        $out.tier | Should -Be 'SIMPLE'
        @($out.files) | Should -Be @('a.js')
    }

    It 'digest changes with an edit and not with a commit' {
        'a' | Set-Content a.js
        $before = Invoke-Blend digest
        $before | Should -Match '^[0-9a-f]{40,64}$'
        git diff --cached --name-only | Should -BeNullOrEmpty
        $null = New-Item -ItemType Directory -Path specs
        'x' | Set-Content specs/report.md
        Invoke-Blend digest | Should -Be $before
        git add a.js
        git commit --quiet -m a
        Invoke-Blend digest | Should -Be $before
        'b' | Add-Content a.js
        Invoke-Blend digest | Should -Not -Be $before
    }

    It 'assigns the same arm as the bash script' {
        Invoke-Blend arms -Id abc -Severity Important -Tier MEDIUM | Should -Be 'review-verify-d'
    }

    It 'pairs every Critical' {
        @(Invoke-Blend arms -Id abc -Severity Critical -Tier MEDIUM).Count | Should -Be 2
    }

    It 'rejects an unknown verdict' {
        Invoke-Blend log -Path v.jsonl -Id abc -Severity Critical -Tier MEDIUM -Arm review-verify-a -Verdict maybe -Reason x
        $LASTEXITCODE | Should -Be 1
        Test-Path v.jsonl | Should -BeFalse
    }

    It 'records a replacement agent and rejects a bad name' {
        Invoke-Blend log -Path v.jsonl -Id abc -Severity Critical -Tier MEDIUM -Arm review-verify-a -Verdict refuted -Reason x -Agent my-verifier
        $LASTEXITCODE | Should -Be 0
        (Get-Content v.jsonl | ConvertFrom-Json).agent | Should -Be 'my-verifier'
        Invoke-Blend log -Path v.jsonl -Id abc -Severity Critical -Tier MEDIUM -Arm review-verify-a -Verdict refuted -Reason x -Agent 'a;b'
        $LASTEXITCODE | Should -Be 1
        @(Get-Content v.jsonl).Count | Should -Be 1
    }

    It 'measures the diff in a repo with no commits' {
        git init --quiet fresh
        Set-Location fresh
        'hello' | Set-Content a.js
        git add a.js
        $out = Invoke-Blend scope | ConvertFrom-Json
        $LASTEXITCODE | Should -Be 0
        $out.tokens | Should -BeGreaterThan 0
    }

    It 'skips files deleted after an earlier branch commit' {
        git update-ref refs/remotes/origin/main HEAD
        git checkout --quiet -b feat
        'a' | Set-Content staged.js
        'b' | Set-Content unstaged.js
        'c' | Set-Content kept.js
        git add .
        git commit --quiet -m feat
        git rm --quiet staged.js
        Remove-Item unstaged.js
        $out = Invoke-Blend scope | ConvertFrom-Json
        @($out.files) | Should -Be @('kept.js')
    }

    It 'splits and normalizes explicit files' {
        $null = New-Item -ItemType Directory -Path src, specs
        'a' | Set-Content src/a.js
        'b' | Set-Content src/b.js
        'c' | Set-Content specs/s.md
        $out = Invoke-Blend scope -Files './src/a.js,src\b.js,.\specs\s.md' | ConvertFrom-Json
        @($out.files) | Should -Be @('src/a.js', 'src/b.js')
        $out.modules | Should -Be 1
    }
}
