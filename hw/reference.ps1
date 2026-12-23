# Baseline Technologies - Versal VMK180 Starter
# Pinned AMD UG1305 reference. Do not execute the project/part selection in that file.
$url='https://raw.githubusercontent.com/Xilinx/Embedded-Design-Tutorials/6d0343f65861ca9c024ba723cd1f7950ec1a2c91/docs/Getting_Started/Versal-EDT/ref_files/EDT_2026.1_PACKAGE/ug1305-embedded-design-tutorial/vmk180/edt_versal.tcl'
$sha='991CDDB14763B9C5019BE65EC33BFFF5616FA9C472978F2E394A8C8DACC1D55F'
if (!(Test-Path -LiteralPath "$Out\ref.tcl")) {
    Invoke-WebRequest -Uri $url -OutFile "$Out\ref.tcl"
}
if ((Get-FileHash "$Out\ref.tcl" -Algorithm SHA256).Hash -ne $sha) { throw 'AMD reference digest mismatch' }
