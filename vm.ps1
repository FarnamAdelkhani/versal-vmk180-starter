# Baseline Technologies - Versal VMK180 Starter
param(
 [Parameter(Mandatory,Position=0)]
 [ValidateSet('check','hardware','software','baseline','ports','probe','capture','run','clean','sim','led','run-led','test','prepare-install')]
 [string]$Command,
 [string]$ToolRoot=$env:AMD_TOOL_ROOT,
 [string]$Com,
 [string]$Template,
 [double]$RequiredGiB,
 [string]$Destination='C:\AMD',
 [ValidateRange(1,16)][int]$Jobs=4,
 [ValidateRange(1,300)][int]$Seconds=12
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot\tools\common.ps1"
. "$Root\tools\serial.ps1"
if ($ToolRoot) { $ToolRoot=(Resolve-Path -LiteralPath $ToolRoot).Path }
if ($Com -and ($Com -cnotmatch '^COM[1-9][0-9]{0,2}$' -or $Com -in 'COM3','COM4')) { throw "Forbidden or invalid port: $Com" }
switch ($Command) {
    prepare-install {
        & "$Root\install\prepare.ps1" -Template $Template -Destination $Destination -RequiredGiB $RequiredGiB
        return
    }
    check { & "$Root\tools\check.ps1" -ToolRoot $ToolRoot; return }
    clean { Clear-Output; return }
    test { & "$Root\tests\offline.ps1"; return }
}
Initialize-Output
function Invoke-BuildTool($Tool,[string[]]$Arguments,$Log) {
    $oldLicense=$env:XILINXD_LICENSE_FILE
    try {
        $localLicense=Join-Path $HOME ".Xilinx\Xilinx.lic"
        if (!$oldLicense -and !$env:LM_LICENSE_FILE -and (Test-Path -LiteralPath $localLicense -PathType Leaf)) {
            $env:XILINXD_LICENSE_FILE=$localLicense
        }
        & $Tool @Arguments 2>&1 | Tee-Object -FilePath $Log | Out-Host
    } finally { $env:XILINXD_LICENSE_FILE=$oldLicense }
    if ($LASTEXITCODE -ne 0) { throw "Tool failed ($LASTEXITCODE). Inspect $Log" }
}
function Confirm-LocalServer {
    $listeners = @(Get-NetTCPConnection -LocalPort 3121 -State Listen -ErrorAction SilentlyContinue)
    if (!$listeners.Count) {
        $server=Require-AmdTool hw_server
        Start-Process -FilePath $server -ArgumentList "-sTCP:127.0.0.1:3121","-I120" -WindowStyle Hidden -WorkingDirectory $Out
        for ($i=0; $i -lt 20; $i++) {
            Start-Sleep -Milliseconds 500
            $listeners = @(Get-NetTCPConnection -LocalPort 3121 -State Listen -ErrorAction SilentlyContinue)
            if ($listeners.Count) { break }
        }
    }
    if ($listeners.Count -ne 1 -or $listeners[0].LocalAddress -ne "127.0.0.1" -or
        (Get-Process -Id $listeners[0].OwningProcess).Name -ne "hw_server") {
        throw "Expected only AMD hw_server on 127.0.0.1 port 3121"
    }
}
function Invoke-Sim {
    if (Test-Path sim.ok) { Remove-Item -LiteralPath sim.ok }
    Invoke-BuildTool (Require-AmdTool xvlog) @('--sv',"$Root\pl\blink.v","$Root\pl\tb.sv") 'compile.log'
    Invoke-BuildTool (Require-AmdTool xelab) @('tb','-s','blink_test') 'elab.log'
    Invoke-BuildTool (Require-AmdTool xsim) @('blink_test','-runall') 'simulation.log'
    if (!(Select-String -Path simulation.log -SimpleMatch 'BLINK_PASS' -Quiet)) { throw 'Simulation did not pass' }
    'passed' | Set-Content sim.ok
}
Push-Location -LiteralPath $Out
try {
    switch ($Command) {
        baseline {
            $ports=@(Get-PortInventory)
            ConvertTo-Json -InputObject $ports | Set-Content before.json
            $ports | Format-Table DeviceID,Name
        }
        ports { Get-NewBoardPorts | Format-Table DeviceID,Name,PNPDeviceID }
        probe {
            Confirm-LocalServer
            Invoke-BuildTool (Require-AmdTool xsdb) @("-no-ini","$Root\sw\probe.tcl") "probe.log"
        }
        capture { Invoke-SerialCapture @((Get-NewBoardPorts).DeviceID) '' $Seconds }
        sim { Invoke-Sim }
        {$_ -in 'hardware','led'} {
            $v=Require-AmdTool vivado
            $variant=if ($Command -eq 'led') {'led'} else {'hw'}
            if (Test-Path $variant) { throw 'Archive needed outputs and run clean before rebuilding' }
            if ($variant -eq 'led') {
                # Always rerun simulation before an LED build.
                Invoke-Sim
            }
            . "$Root\hw\reference.ps1"
            Invoke-BuildTool $v @('-mode','batch','-source',"$Root\hw\build.tcl",'-log',"$variant.log",'-nojournal','-tclargs',$variant,"$Jobs") "$variant.console.log"
            $logs=@(Get-ChildItem "$variant\vm.runs" -Recurse -Filter runme.log)+@(Get-Item "$variant.log")
            if (@($logs | Select-String -Pattern "^\s*(CRITICAL WARNING|ERROR):").Count -gt 0) { throw 'Critical warning in Vivado logs' }
            foreach ($ext in 'pdi','xsa') { if (!(Get-Item "$variant.$ext").Length) { throw "Empty $ext" } }
            Get-Content "$variant.target" | Set-Content "$variant.ok"
        }
        software {
            if (!(Test-Path hw.ok)) { throw 'Build hardware first' }
            $v=Require-AmdTool vitis
            Invoke-BuildTool $v @('-s',"$Root\sw\build.py") 'vitis.log'
            if (!(Get-Item hello.elf).Length) { throw 'Missing application' }
            'built' | Set-Content sw.ok
        }
        run {
            if (!(Test-Path hw.ok) -or !(Test-Path sw.ok)) { throw 'Build hardware and software first' }
            Confirm-LocalServer
            $loader=Require-AmdTool xsdb
            $ports=if ($Com) { $Com } else { (Get-NewBoardPorts).DeviceID }
            Invoke-SerialCapture @($ports) $loader $Seconds
        }
        run-led {
            if (!(Test-Path led.ok)) { throw 'Simulate and build led first' }
            Confirm-LocalServer
            Invoke-BuildTool (Require-AmdTool xsdb) @("-no-ini","$Root\sw\load.tcl",'led') 'led-xsdb.log'
            if (Select-String -Path led-xsdb.log -Pattern 'PLM Error|error during programming|occurred during programming' -Quiet) { throw 'JTAG programming failed. Inspect led-xsdb.log' }
        }
    }
} finally { Pop-Location }
