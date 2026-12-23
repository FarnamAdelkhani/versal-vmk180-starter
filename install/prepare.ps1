# Baseline Technologies - Versal VMK180 Starter
param([Parameter(Mandatory)][string]$Template,[string]$Destination='C:\AMD',
      [ValidateRange(0,10000)][double]$RequiredGiB=0)
$ErrorActionPreference='Stop'
. "$PSScriptRoot\..\tools\common.ps1"
$plan=Get-Content "$PSScriptRoot\plan.json" -Raw | ConvertFrom-Json
if ($Destination -notmatch '^[A-Z]:\\[A-Za-z0-9_-]+$') { throw 'Choose a short path such as C:\AMD' }
$free=(Get-PSDrive $Destination.Substring(0,1)).Free/1GB
"Free: $([math]::Round($free,2)) GiB"
if (!$RequiredGiB) { Write-Warning "Draft only. Verify required disk space with AMD before installation." }
if ($free -lt $RequiredGiB) { throw 'Not enough space' }
$lines=Get-Content -LiteralPath $Template
if ($lines -match '^\s*(?:Password|Token|Auth|LicenseFile|UserName)\s*=') { throw 'Use a clean AMD ConfigGen template' }
foreach ($field in 'Destination','Modules','InstallOptions') {
    if (@($lines -match "^$field=").Count -ne 1) {throw "Unexpected installer schema: $field"}
}
if (@($lines -match "^Product=").Count -ne 1 -or @($lines -match "^Edition=").Count -ne 1 -or $lines -notcontains "Product=Vitis" -or $lines -notcontains "Edition=Vitis Unified Software Platform") { throw 'Select full Vitis in ConfigGen' }
$enabled=@{}
$changed=foreach ($line in $lines) {
    if ($line -match '^(CreateDesktopShortcuts|CreateFileAssociation|CreateShortcutsForAllUsers)=') { $Matches[1]+"=0"; continue }
    if ($line -match '^Destination=') { "Destination=$Destination"; continue }
    if ($line -notmatch '^(Modules|InstallOptions)=(.+)$') { $line; continue }
    $section=$Matches[1]
    $entries=$Matches[2].Split(',')
    $result=foreach ($item in $entries) {
        if ($item -notmatch '^(.+):([01])$') {throw "Unrecognized $section entry"}
        $name=$Matches[1].Trim()

        $value="0"
        if ($section -eq "Modules" -and $name -eq "DocNav") { $value="1"; $enabled.docnav++ }
        if ($section -eq "Modules" -and $name -eq $plan.device) { $value="1"; $enabled.device++ }
        if ($section -eq "InstallOptions" -and $name -match $plan.driver) { $value="1"; $enabled.driver++ }
        $name+':'+$value
    }
    "$section=$($result -join ',')"
}
if ($enabled.docnav -ne 1 -or $enabled.device -ne 1 -or $enabled.driver -ne 1) { throw "Expected DocNav, one XCVM1802 module and one cable driver option" }
Initialize-Output
$file=if ($RequiredGiB) { "install_config.txt" } else { "install_config.draft.txt" }
$changed | Set-Content "$Out\$file" -Encoding utf8NoBOM
"Prepared build\$file. No installation started."
