# Baseline Technologies - Versal VMK180 Starter
$ErrorActionPreference='Stop'
. "$PSScriptRoot\..\tools\common.ps1"
. "$Root\tools\serial.ps1"
function Must-Reject([scriptblock]$Block,[string]$Expected) {
    try { & $Block } catch {
        if ($_.Exception.Message -match $Expected) {return}
        throw
    }
    throw "Expected rejection: $Expected"
}
Get-ChildItem $Root -Recurse -Filter *.ps1 | Where-Object FullName -NotLike "$Out\*" | ForEach-Object {
    $errors=$null
    [void][Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$null,[ref]$errors)
    if ($errors) {throw "$($_.Name): $errors"}
}
$ft=[pscustomobject]@{Name='USB Serial Port';DeviceID='COM8';PNPDeviceID='FTDIBUS\VID_0403+PID_6011+TESTB\0000'}
Assert-Port 'COM8' @($ft)
foreach ($name in 'COM3','COM4','COM03','com4','COM4:','\\.\COM3','COM8 ') {
    Must-Reject { Assert-Port $name @($ft) } 'Forbidden'
}
Must-Reject { Assert-Port COM8 @($ft,$ft) } 'verified FT4232'
$ft.Name='XDS110'
Must-Reject { Assert-Port COM8 @($ft) } 'verified FT4232'
Must-Reject { & "$Root\vm.ps1" run -Com COM3 } 'Forbidden'
Must-Reject { & "$Root\vm.ps1" capture -Com COM4 } 'Forbidden'
$ToolRoot=Join-Path $Root 'nonexistent-toolchain'
Must-Reject {Require-AmdTool vivado} 'Missing vivado'
& python.exe "$Root\tests\offline.py"
if ($LASTEXITCODE) {throw 'Python checks failed'}
'PASS PowerShell parsing, port rejection and missing-tool checks'
