# Baseline Technologies - Versal VMK180 Starter
function Get-NewBoardPorts {
    if (!(Test-Path "$Out\before.json")) { throw 'Record baseline with board unplugged first' }
    $before=@(Get-Content "$Out\before.json" -Raw | ConvertFrom-Json)
    $inventory=@(Get-PortInventory)
    foreach ($p in $inventory) {
        if ($p.DeviceID -in $before.DeviceID -or $p.PNPDeviceID -in $before.PNPDeviceID) { continue }
        try { Assert-Port $p.DeviceID $inventory } catch { continue }
        $p
    }
}
function Invoke-SerialCapture([string[]]$Ports,[string]$Loader,[int]$Seconds) {
    $eligible=@(Get-NewBoardPorts)
    if (!$Ports.Count) { throw 'No new FT4232 UARTs. Check J207 and drivers.' }
    foreach ($name in $Ports) { Assert-Port $name $eligible }
    $open=@{}
    $streams=@{}
    $stamp=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    try {
        foreach ($name in $Ports) {
            $port=[IO.Ports.SerialPort]::new($name,115200,'None',8,'One')
            $port.Handshake='None'
            $port.DtrEnable=$false
            $port.RtsEnable=$false
            $port.ReadBufferSize=65536
            $open[$name]=$port
            $port.Open()
            $file="$Out\$stamp-$name.log"
            $streams[$name]=[IO.StreamWriter]::new($file,$false,[Text.Encoding]::ASCII)
            $streams[$name].AutoFlush=$true
            Write-Host "Capturing $file"
        }
        $job=$null
        if ($Loader) {
            $job=Start-Job -ArgumentList $Loader,$Out,$Root -ScriptBlock {
                param($exe,$dir,$src)
                Set-Location -LiteralPath $dir
                & $exe -no-ini "$src\sw\load.tcl" hw *> "$dir\xsdb.log"
                if ($LASTEXITCODE -ne 0 -or (Select-String -Path xsdb.log -Pattern 'PLM Error|error during programming|occurred during programming' -Quiet)) { throw "XSDB failed. Inspect $dir\xsdb.log" }
            }
        }
        $start=[Diagnostics.Stopwatch]::StartNew()
        $deadline=$Seconds
        $tail=@{}
        $seen=@()
        do {
            foreach ($name in $Ports) {
                $data=$open[$name].ReadExisting()
                if (!$data) { continue }
                $streams[$name].Write($data)
                $s=$tail[$name]+$data
                if ($s.Contains('Hello World from VMK180 | Cortex-A72 core 0') -and $name -notin $seen) { $seen+=$name }
                $tail[$name]=$s.Substring([Math]::Max(0,$s.Length-90))
            }
            if ($job -and $job.State -in 'Failed','Stopped','Completed') {
                Receive-Job $job -ErrorAction Stop
                Remove-Job $job
                $job=$null
                $deadline=$start.Elapsed.TotalSeconds+$Seconds
            }
            if ($job -and $start.Elapsed.TotalSeconds -gt 180) { throw 'JTAG timeout. Inspect xsdb.log before retrying.' }
            Start-Sleep -Milliseconds 30
        } while ($job -or $start.Elapsed.TotalSeconds -lt $deadline)
        if ($Loader -and $seen.Count -ne 1) { throw 'Expected the greeting on exactly one UART. Inspect the captured logs.' }
        if ($seen.Count) { "Greeting verified on $seen" }
    } finally {
        if ($job) { Stop-Job $job; Remove-Job $job }
        foreach ($p in $open.Values) { $p.Dispose() }
        foreach ($s in $streams.Values) { $s.Dispose() }
    }
}
