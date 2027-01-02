#Requires -Version 5.1
<#
.SYNOPSIS
    Pre-ship verification gate for vibe-coding-workshop.

.DESCRIPTION
    The gate is seventeen ratchets, the metadata unit tests and exercise validation. The structure ratchet,
    fleet_ratchets.structure_ratchet, fails when a new file passes 1,000 lines, a new
    function 100 lines or a flat directory 40 modules, and when a baselined
    offender grows past its size in .structure-ratchet-baseline.json. The
    instruction ratchet, fleet_ratchets.instruction_ratchet, fails when a rule-hit count
    in CLAUDE.md or AGENTS.md rises above .instruction-ratchet-baseline.json or a
    file passes its size cap. The doc-refs ratchet, fleet_ratchets.doc_refs_ratchet, fails
    when README.md, CLAUDE.md or docs/ names a path, module, link or port that does not
    exist beyond .doc-refs-ratchet-baseline.json. The dead-code ratchet,
    fleet_ratchets.dead_code_ratchet, fails when a new Python function, class or method
    appears that nothing in the repo refers to, beyond .dead-code-ratchet-baseline.json.
    The static ratchet, fleet_ratchets.static_ratchet, fails on a new duplicated block (jscpd
    through npx), unused import or variable, or likely-bug and security finding (ruff)
    beyond .static-ratchet-baseline.json. The docs ratchet, fleet_ratchets.docs_ratchet, fails when
    the root README.md passes its size budget or README.md and docs/ gain issue references,
    dated headings or changelog headings beyond .docs-ratchet-baseline.json. The comment ratchet, fleet_ratchets.comment_ratchet, fails
    when a file gains issue references (#NNN) in its Python, JS, CSS or PowerShell comments
    beyond .comment-ratchet-baseline.json. The conventions ratchet,
    fleet_ratchets.conventions_ratchet, fails when a Python file gains a spawn without
    creationflags (no-window), a hardcoded drive path (no-drive-path) or a blocking
    spawn without timeout= (subprocess-timeout) beyond
    .conventions-ratchet-baseline.json. The runtime write ratchet,
    fleet_ratchets.runtime_write_ratchet, fails when a Python file gains a write target
    that resolves under a code folder beyond .runtime-write-ratchet-baseline.json; a
    new target it cannot resolve is exit 3. The design lint
    ratchet, fleet_ratchets.design_lint_ratchet, fails when a Streamlit demo or exercise gains
    a hard-coded colour or font beyond .ratchets/design-lint.json. The request budget ratchet,
    fleet_ratchets.request_budget_ratchet, fails when a fixed-rate browser poll that reaches a server,
    a poll under 2 s, an undeclared fast server loop, a submit to the shared default pool or a web
    app without the timing middleware is new beyond .request-budget-ratchet-baseline.json. The
    personal data ratchet, fleet_ratchets.personal_data_ratchet, fails when a tracked file's count of
    personal-data hits rises above .ratchets/personal-data.json. The start here ratchet,
    fleet_ratchets.start_here_ratchet, fails when docs/start-here.md or docs/quick-reference.md is
    missing or holds template text, or the README does not link the start page. The security
    ratchet, fleet_ratchets.security_ratchet, fails on a new High scanner finding, or a new finding
    in a touched file, beyond .ratchets/security.json. The port host
    ratchet, fleet_ratchets.port_host_ratchet, fails when a script or code file gains a port or
    host literal beyond .ratchets/port-host.json. The clean tree ratchet,
    fleet_ratchets.clean_tree_ratchet, fails when the start smoke (scripts/start_smoke.py) writes
    into the work tree beyond .ratchets/clean-tree.json. The
    metadata test stage runs every
    content/metadata/test_*.py module by discovery (the dashboard's candidate_status state
    machine and its Phase 2 sync), so a new test module is gated with no list to edit.
    It runs with bytecode writing off, between that ratchet's --snapshot and --probe,
    which fail the gate on any file the run leaves under a code folder. The last stage,
    scripts/validate_exercises.py, runs every exercise's setup script then its solution and
    fails the gate if any of them exits non-zero. Each ratchet is opt-in via its .fleet.toml table. Exit 3 means
    "not confirmed" (git unusable, an unparseable file) and fails the gate, never
    passes it.

    Run from anywhere:  & .\scripts\verify-before-ship.ps1

    Verdict line: the last line on stdout is `GATE-RESULT: PASS` or
    `GATE-RESULT: FAIL`, on every path that can still run code. Never pipe the
    gate when its exit code matters (a pipeline reports its last command's
    status, so `... | tail -40` turns a red run green); a caller that cannot
    avoid a pipe asserts on that line. A run with no such line is not a pass.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

# gate-verdict:begin
# The verdict is the last stdout line of every path that can still run code. A
# terminating error under the "Stop" preference above would otherwise print to
# stderr only and exit 1, leaving a piped caller an empty, apparently clean run,
# so the trap reports it on stdout first. A stage's own exit code (including 3,
# "not confirmed") is the gate's exit code; any non-zero code prints FAIL.
function Write-GateResult($verdict) {
    Write-Host "GATE-RESULT: $verdict"
}

function Complete-Gate([int]$Code) {
    Write-GateResult $(if ($Code -eq 0) { "PASS" } else { "FAIL" })
    exit $Code
}

trap {
    Write-Host ""
    Write-Host "[FAIL] the gate aborted on an unhandled error:" -ForegroundColor Red
    Write-Host ("       {0}" -f $_.Exception.Message) -ForegroundColor Red
    Complete-Gate 1
}

function Invoke-Stage {
    param([string]$Name, [scriptblock]$Body)
    Write-Host "==> $Name" -ForegroundColor Cyan
    & $Body
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        if ($code -eq 3) {
            Write-Host "[FAIL] ${Name}: NOT CONFIRMED (exit 3) - counts as a failure" -ForegroundColor Red
        } else {
            Write-Host "[FAIL] $Name failed (exit $code)" -ForegroundColor Red
        }
        Complete-Gate $code
    }
}
# gate-verdict:end

Set-Location (Join-Path $PSScriptRoot "..")

$py = ".\.venv\Scripts\python.exe"
if (-not (Test-Path $py)) {
    Write-Host "[FAIL] .venv not found at $py" -ForegroundColor Red
    Write-Host "       Create it and run: $py -m pip install -r requirements.txt" -ForegroundColor Red
    Complete-Gate 1
}

$stages = @(
    @{ Name = "structure ratchet";   Script = "fleet_ratchets.structure_ratchet" },
    @{ Name = "instruction ratchet"; Script = "fleet_ratchets.instruction_ratchet" },
    @{ Name = "doc refs ratchet";    Script = "fleet_ratchets.doc_refs_ratchet" },
    @{ Name = "dead code ratchet";   Script = "fleet_ratchets.dead_code_ratchet" },
    @{ Name = "static ratchet";      Script = "fleet_ratchets.static_ratchet" },
    @{ Name = "docs ratchet";        Script = "fleet_ratchets.docs_ratchet" },
    @{ Name = "comment ratchet";     Script = "fleet_ratchets.comment_ratchet" },
    @{ Name = "conventions ratchet"; Script = "fleet_ratchets.conventions_ratchet" },
    @{ Name = "runtime write ratchet"; Script = "fleet_ratchets.runtime_write_ratchet" },
    @{ Name = "design lint ratchet"; Script = "fleet_ratchets.design_lint_ratchet" },
    @{ Name = "request budget ratchet"; Script = "fleet_ratchets.request_budget_ratchet" },
    @{ Name = "glossary ratchet"; Script = "fleet_ratchets.glossary_ratchet" },
    @{ Name = "personal data ratchet"; Script = "fleet_ratchets.personal_data_ratchet" },
    @{ Name = "start here ratchet"; Script = "fleet_ratchets.start_here_ratchet" },
    @{ Name = "security ratchet"; Script = "fleet_ratchets.security_ratchet" },
    @{ Name = "port host ratchet"; Script = "fleet_ratchets.port_host_ratchet" },
    @{ Name = "clean tree ratchet"; Script = "fleet_ratchets.clean_tree_ratchet" },
    @{ Name = "gate verdict test";   Script = "scripts/test_gate_result.py" }
)

foreach ($stage in $stages) {
    $script = $stage.Script
    # A ratchet is a package module; the verdict test is a script of this repo.
    if ($script -like "*.py") {
        Invoke-Stage $stage.Name { & $py $script }
    } else {
        Invoke-Stage $stage.Name { & $py -m $script }
    }
}

# The metadata modules import their siblings by bare name, so discovery runs from content/metadata/.
# $LASTEXITCODE is read before Pop-Location so the unittest exit code is what Invoke-Stage sees.
$snapshot = Join-Path ([System.IO.Path]::GetTempPath()) ("runtime-write-" + [guid]::NewGuid().ToString("N") + ".json")
Invoke-Stage "runtime write snapshot" { & $py -m fleet_ratchets.runtime_write_ratchet --snapshot $snapshot }
$env:PYTHONDONTWRITEBYTECODE = "1"
$pyAbs = (Resolve-Path $py).Path
Invoke-Stage "metadata unit tests" {
    Push-Location content/metadata
    try {
        & $pyAbs -m unittest discover -p "test_*.py"
    } finally {
        Pop-Location
    }
}
Remove-Item Env:PYTHONDONTWRITEBYTECODE
Invoke-Stage "runtime write probe" { & $py -m fleet_ratchets.runtime_write_ratchet --probe $snapshot }
Remove-Item $snapshot -ErrorAction SilentlyContinue

Invoke-Stage "exercise validation" { & $py scripts/validate_exercises.py }

Write-Host "[OK] verify-before-ship passed" -ForegroundColor Green
Complete-Gate 0
