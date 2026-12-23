# Baseline Technologies - Versal VMK180 Starter
$Root = Split-Path -Parent $PSScriptRoot
$Out = Join-Path $Root 'build'
function Find-AmdTool([string]$Name) {
    $names = @("$Name.bat","$Name.exe","$Name.cmd")
    $dirs = @()
    if ($ToolRoot) {
        $dirs += $ToolRoot
    } else {
        foreach ($n in $names) {
            $found = Get-Command $n -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($found) { return $found.Source }
        }
        $dirs += @($env:XILINX_VIVADO,$env:XILINX_VITIS,'C:\AMD','C:\Xilinx','C:\AMDDesignTools','C:\Program Files\AMD')
    }
    foreach ($dir in $dirs) {
        if (!$dir -or !(Test-Path -LiteralPath $dir -PathType Container)) { continue }
        foreach ($rel in '.','bin','Vivado\bin','Vitis\bin','20*.*\Vivado\bin','20*.*\Vitis\bin','Vivado\20*.*\bin','Vitis\20*.*\bin') {
            foreach ($n in $names) {
                $hit=Get-Item -Path (Join-Path $dir "$rel\$n") -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
                if ($hit) { return $hit.FullName }
            }
        }
    }
}
function Require-AmdTool($Name) {
    $p=Find-AmdTool $Name
    if (!$p) { throw "Missing $Name. Pass -ToolRoot pointing to the AMD release directory." }
    return $p
}
function Get-PortInventory {
    # Win32_SerialPort omits some FTDI virtual ports. Query present PnP devices instead.
    foreach ($device in Get-PnpDevice -PresentOnly -Class Ports -ErrorAction SilentlyContinue) {
        if ($device.FriendlyName -match "\((COM[1-9][0-9]{0,2})\)$") {
            [pscustomobject]@{DeviceID=$Matches[1];Name=$device.FriendlyName;PNPDeviceID=$device.InstanceId}
        }
    }
}
function Assert-Port($Port,$Inventory) {
    if ($Port -cnotmatch '^COM[1-9][0-9]{0,2}$' -or $Port -in 'COM3','COM4') { throw "Forbidden or invalid port: $Port" }
    $match=@($Inventory | Where-Object { $_.DeviceID -eq $Port })
    if ($match.Count -ne 1 -or $match[0].Name -match 'XDS110' -or $match[0].PNPDeviceID -notmatch '^(FTDIBUS|USB)\\.*VID_0403[+&]PID_6011') {
        throw "$Port is not a verified FT4232 candidate"
    }
}
function Assert-SafeTree([string]$Path) {
    $item=Get-Item -LiteralPath $Path -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Refusing link: $Path" }
    if ($item.PSIsContainer) {
        foreach ($child in Get-ChildItem -LiteralPath $Path -Force) { Assert-SafeTree $child.FullName }
    }
}
function Clear-Output {
    $target=[IO.Path]::GetFullPath((Join-Path $Root 'build'))
    if ((Split-Path $target -Parent) -ne $Root -or (Split-Path $target -Leaf) -ne 'build') { throw 'Unsafe output path' }
    if (Test-Path -LiteralPath $target) {
        Assert-SafeTree $target
        if (!(Test-Path -LiteralPath "$target\.vmk-generated" -PathType Leaf)) { throw 'Unmarked build directory' }
        Remove-Item -LiteralPath $target -Recurse -Force
    }
}
function Initialize-Output {
    if (!(Test-Path -LiteralPath $Out)) {
        New-Item -ItemType Directory -Path $Out | Out-Null
        New-Item -ItemType File -Path "$Out\.vmk-generated" | Out-Null
    }
    if (((Get-Item -LiteralPath $Out -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -or !(Test-Path -LiteralPath "$Out\.vmk-generated")) { throw 'Unsafe build directory' }
}
