param([string[]]$Only = @())

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$projectGodot = & (Join-Path $PSScriptRoot 'get_project_godot.ps1')
$godotBinary = $projectGodot.Console
$evidenceFolder = Join-Path $projectRoot 'production/qa/main_integration'
New-Item -ItemType Directory -Path $evidenceFolder -Force | Out-Null
$importLog = Join-Path $evidenceFolder 'import.log'
& $godotBinary --headless --path $projectRoot --editor --import --quit *> $importLog
if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $importLog -Pattern 'SCRIPT ERROR|Parse Error|ERROR:' -Quiet)) {
    Get-Content -LiteralPath $importLog -Tail 30
    throw '整合工程导入失败'
}
$suites = [ordered]@{
    desktop = 'tests/test_runner.gd'
    manager = 'tests/animation_lab/test_manager_animation.gd'
    application_modes = 'tests/integration/test_application_modes.gd'
    gdesigner_runtime = 'tests/integration/test_gdesigner_runtime.gd'
    cat_bar = 'tests/cat_bar/run_cat_bar_tests.gd'
    particle_fluid = 'tests/particle_fluid_2d/run_particle_fluid_tests.gd'
    shaker = 'tests/cocktail_shaker_lab/run_cocktail_shaker_lab_tests.gd'
    assets = 'tests/cat_bar/run_asset_validation.gd'
    stability = 'tests/cat_bar/run_cat_bar_stability.gd'
    performance = 'tests/cat_bar/run_cat_bar_performance.gd'
}
$reportPath = Join-Path $evidenceFolder 'results.json'
$results = @()
if ($Only.Count -gt 0 -and (Test-Path -LiteralPath $reportPath)) {
    $previous = Get-Content -LiteralPath $reportPath -Raw | ConvertFrom-Json
    if ($previous.engine -eq $projectGodot.Version) {
        $results = @($previous.results | Where-Object { $_.suite -notin $Only })
    }
}
foreach ($suite in $suites.GetEnumerator()) {
    if ($Only.Count -gt 0 -and $suite.Key -notin $Only) { continue }
    $testLog = Join-Path $evidenceFolder ($suite.Key + '.log')
    & $godotBinary --headless --path $projectRoot --script ('res://' + $suite.Value) *> $testLog
    $testExit = $LASTEXITCODE
    $hasErrors = Select-String -LiteralPath $testLog -Pattern 'SCRIPT ERROR|Parse Error|ERROR:' -Quiet
    $success = $testExit -eq 0 -and -not $hasErrors
    $results += [pscustomobject]@{ suite = $suite.Key; script = $suite.Value; exit_code = $testExit; success = $success }
    Write-Output ($suite.Key + ': ' + $(if ($success) { 'PASS' } else { 'FAIL' }))
    if (-not $success) { Get-Content -LiteralPath $testLog -Tail 30 }
}
$report = [ordered]@{ engine = $projectGodot.Version; results = $results }
$report | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $reportPath -Encoding utf8
if ($results.Where({ -not $_.success }).Count -gt 0) { throw '整合回归存在失败，详见 production/qa/main_integration' }
