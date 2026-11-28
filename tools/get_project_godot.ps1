$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$pin = (Get-Content -Raw -LiteralPath (Join-Path $projectRoot '.godot-version')).Trim()
$release = ($pin -split '\.stable\.official\.', 2)[0]
$baseName = "Godot_v$release-stable_win64"
$consoleName = "${baseName}_console.exe"
$consolePath = "D:\Godot\$consoleName"
if (-not (Test-Path -LiteralPath $consolePath -PathType Leaf)) {
    $command = Get-Command $consoleName -CommandType Application -ErrorAction SilentlyContinue
    if (-not $command) { throw "请将 $consoleName 安装到 D:\Godot 或加入 PATH。" }
    $consolePath = $command.Source
}
$version = (& $consolePath --headless --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $version -ne $pin) {
    throw "项目需要 Godot $pin，$consolePath 返回 $version。"
}
[pscustomobject]@{
    Console = $consolePath
    Gui = Join-Path (Split-Path -Parent $consolePath) "$baseName.exe"
    Version = $version
}
