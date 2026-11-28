param([switch]$CatBar)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$godot = & (Join-Path $PSScriptRoot 'get_project_godot.ps1')

# 首次克隆也先生成全局脚本类型缓存，再启动独立桌面窗口。
$importProcess = Start-Process -FilePath $godot.Console -ArgumentList @('--headless', '--path', ('"' + $projectRoot + '"'), '--editor', '--import', '--quit') -WindowStyle Hidden -Wait -PassThru
if ($importProcess.ExitCode -ne 0) {
    throw "Godot 资源导入失败，退出码：$($importProcess.ExitCode)"
}
$launchArguments = @('--path', ('"' + $projectRoot + '"'))
if ($CatBar) { $launchArguments += @('--', '--cat-bar') }
Start-Process -FilePath $godot.Gui -ArgumentList $launchArguments -WindowStyle Hidden
