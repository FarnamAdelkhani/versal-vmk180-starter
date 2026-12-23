# Full Vitis 2026.2 for Windows

Use the full Vitis package with Vivado, XCVM1802, DocNav and cable drivers. The GUI installation and ConfigGen workflow were tested on Windows. Unattended installation has not been exercised. Keep the installer and any authentication material outside Git. The plan file is input to the configuration script only.

1. Sign in at [AMD](https://www.amd.com/en/support/downloads/adaptive-socs-and-fpgas/development-tools/2026-2.html) and download **AMD Unified Installer for FPGAs & Adaptive SoCs 2026.2, Windows Self Extracting Web Installer** (235.81 MB) to Downloads. Verify the signature using the current AMD verification instructions. Avoid the embedded-only package.
2. With permission to run the AMD executable, extract the [batch client](https://docs.amd.com/r/en-US/ug973-vivado-release-notes-install-license/Extract-Web-Installer-Batch-Mode-Client) to a fresh local folder. Windows requires an administrator for the batch installer. Use a new empty folder. Elevate only for the two xsetup commands. The signed package contains bin/xsetup.bat, which checks administrator privileges before processing any arguments. Inspect its own help first.

```powershell
$exe="$HOME\Downloads\FPGAs_AdaptiveSoCs_Unified_SDI_2026.2_1109_1430_Win64.exe"
Get-AuthenticodeSignature $exe | Select-Object Status,StatusMessage
# Continue only after verifying AMD's download and authorizing execution.

$wi="$HOME\wi262"
if (Test-Path $wi) { throw "Choose a new directory" }
New-Item -ItemType Directory -Path $wi
tar.exe -xf $exe -C $wi
if ($LASTEXITCODE) { throw "Extraction failed" }
# In Administrator PowerShell
Set-Location "$HOME\wi262\bin" -ErrorAction Stop
.\xsetup.bat -h
.\xsetup.bat -b ConfigGen
```

3. Select Vitis (1) and full Vitis Unified Software Platform if prompted. Avoid piping echo with trailing whitespace. Invalid input can cause an endless retry. Close the administrator shell. In regular PowerShell generate the draft.

```powershell
Set-Location C:\Git\vmk
$template="$HOME\.Xilinx\install_config.txt"
.\vm.cmd prepare-install -Template $template
```

4. Compare build\install_config.draft.txt with the graphical installer. This release exposes individual device modules. Only xcvm1802, DocNav and Install Cable Drivers should be enabled on the Modules and InstallOptions lines. Full Vitis supplies the base tools. Verify Vivado in the summary. Keep all Xilinx Platform Cable USB II cables disconnected. Use C:\AMD and include staging space in the disk estimate. The 2026.2 selection screen showed a 21.97 GB download and 78.94 GB required. The local check used 101 GiB as a conservative combined allowance. Recheck for other versions or selections. The local batch help lists no estimate-only action. Once the summary is checked, cancel the graphical installer for a batch installation.

```powershell
$size=[math]::Ceiling([double](Read-Host "Required GiB including staging on C"))
if ($size -le 0) { throw "Positive estimate required" }
.\vm.cmd prepare-install -Template $template -RequiredGiB $size
```

5. After reviewing build\install_config.txt and authorizing installation, use Administrator PowerShell under the same account. Run .\xsetup.bat -b AuthTokenGen in the extracted bin folder and enter credentials privately. Review the applicable terms locally. Only after personally accepting both agreements and authorizing the cable drivers, the user can run the command below. It passes agreement flags. No agreement was accepted during configuration.

```powershell
.\xsetup.bat -a XilinxEULA,3rdPartyEULA -b Install -c C:\Git\vmk\build\install_config.txt
```

6. Redeem the kit voucher privately through AMD and verify Versal coverage and version limits. Check installed tool help and catalog before attempting a build. Run the inventory and offline tests in the [build guide](../README.md).
