# Baseline Technologies - Versal VMK180 Starter
param([string]$ToolRoot=$env:AMD_TOOL_ROOT)
$ErrorActionPreference='Stop'
. "$PSScriptRoot\common.ps1"
$os=Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
"Windows $($os.DisplayVersion) build $($os.CurrentBuild).$($os.UBR) | threads $env:NUMBER_OF_PROCESSORS"
Get-PSDrive -PSProvider FileSystem | Where-Object Name -Match '^[A-Z]$' | Select-Object Name,@{n='GiBFree';e={[Math]::Round($_.Free/1GB,1)}} | Format-Table
foreach ($t in 'git','python','vivado','vitis','xsdb','hw_server','xvlog','xelab','xsim') {
    $p=Find-AmdTool $t
    if (!$p) { "$t : missing"; continue }
    if ($t -in 'python','git') { $v=& $p --version } else {
        $v=[regex]::Match($p,'20[0-9]{2}\.[0-9]+').Value
        if (!$v) { $v=(Get-Item -LiteralPath $p).VersionInfo.ProductVersion }
        if (!$v) { $v='unknown' }
    }
    "$t : $p ($v)"
}
"License path variable present: $([bool]($env:XILINXD_LICENSE_FILE -or $env:LM_LICENSE_FILE))"
if ((Test-Path "$Out\hw.console.log") -and (Select-String -Path "$Out\hw.console.log" -SimpleMatch "Common 17-3969" -Quiet)) {
    "Last hardware attempt failed Vivado license checkout before device selection. Retry hardware after licensing."
} elseif (Test-Path "$Out\hw.ok") {
    "XCVM1802: previously built on this host per build record. Current entitlement still requires AMD verification."
} else { 'XCVM1802 license: UNKNOWN. Verify in AMD License Manager and by device image generation.' }
try {
    $ports=@(Get-PortInventory)
    if (!$ports.Count) { 'No COM ports detected' }
    $ports | Format-Table DeviceID,Name
    $pnp=@(Get-PnpDevice -PresentOnly | Where-Object InstanceId -match 'VID_0403[&+]PID_6011|VID_03FD|VID_1443')
    if ($pnp.Count) { 'Possible JTAG/USB devices (chain unverified):'; $pnp | Format-Table Status,Class,FriendlyName }
    else { 'No FT4232 or AMD/Digilent JTAG candidates detected' }
} catch { "PnP inventory unavailable: $($_.Exception.Message)" }
