# Versal VMK180 Starter

**Baseline Technologies** · 1.0.0-rc.1 · [Apache 2.0](LICENSE)

Windows build scripts for the AMD Versal VMK180. The base design exports a fixed hardware platform and runs a standalone application on Cortex-A72 core 0. A separate PL design drives the green DS6 user LED at approximately 1 Hz.

[Tool installation](install/README.md) · [Design and extension guide](docs/design.md) · [Board validation](docs/validation.md)

## Build from a fresh checkout

Use a short local path such as `C:\Git\vmk`. Install Vivado and Vitis 2026.2 with XCVM1802 support, cable drivers and a valid device license. The launcher needs PowerShell 7. Offline checks additionally use Python 3 with tkinter and Git. Vitis uses its own Python interpreter.

```powershell
.\vm.cmd check
.\vm.cmd test
.\vm.cmd hardware
.\vm.cmd software
```

Stop if a command fails. Hardware downloads a pinned AMD reference on first use. Review `build/hw.timing.rpt`, `build/hw.drc.rpt` and the Vivado log before loading the board.

| Command | Result under `build/` |
| --- | --- |
| `hardware` | `hw.pdi`, `hw.xsa`, target ID, timing and DRC reports |
| `software` | `hello.elf` and the Vitis workspace in `vws/` |
| `sim` | XSim testbench and `simulation.log` with `BLINK_PASS` |
| `led` | Repeats simulation, builds `led.pdi` and `led.xsa`, verifies pin assignment |
| `clean` | Removes the marked build tree, including captures and port inventory |

For a rebuild, save any needed results outside the checkout before running `.\vm.cmd clean`. Regenerate both hardware and software after changing the platform. Build markers record successful runs and do not detect source changes.

## Run on hardware

1. With USB J207 disconnected, run `.\vm.cmd baseline` to record the existing ports.
2. Power off the board. Set SW1 to ON, ON, ON, ON for JTAG boot. Connect a data cable to J207 and the kit power supply, then turn on SW13.
3. Close serial terminals. Run the checks below. Confirm that exactly one VMK180 is attached and that all newly listed FT4232 ports belong to it.

```powershell
.\vm.cmd ports
.\vm.cmd probe
.\vm.cmd capture -Seconds 10
```

JTAG boot can be silent. The probe starts a loopback hardware server on port 3121 if needed. The two load commands below reset the target and replace its volatile image. Neither writes a boot device.

```powershell
.\vm.cmd run -Seconds 15
```

Capture starts before programming at 115200 8N1. Look for `Hello World from VMK180 | Cortex-A72 core 0` in exactly one timestamped COM log. Only after identifying the UART, select it explicitly on later runs, for example `.\vm.cmd run -Com COM6`. COM3, COM4 and XDS110 ports are rejected.

## Separate LED test

Run `.\vm.cmd led`. Check the LED timing, DRC and I/O reports, then run `.\vm.cmd run-led`. Look for DS6 between the DDR4 DIMM and SW6. Loading this design replaces the A72 demonstration.

## Configuration

- Set `AMD_TOOL_ROOT` or pass `-ToolRoot C:\AMD\2026.2` to select a release. Use `-Jobs 4` to set parallel Vivado jobs.
- The launcher looks for `pwsh.exe` on PATH, in the standard PowerShell 7 folder, then in the single-line path file `%LOCALAPPDATA%\VMK180\pwsh.path`. For portable installations, put the full executable path there without quotes.
- Use Vivado License Manager or the AMD license environment variables. With neither variable set, build commands can use `$HOME\.Xilinx\Xilinx.lic` for the child process. Keep license files and credentials outside the repository.

## License and contributions

Original project material is offered under the [Apache License 2.0](LICENSE). The AMD tutorial reference retains its MIT license. See [NOTICE](NOTICE) and [third-party notices](THIRD_PARTY_NOTICES.md). AMD software and an appropriate device license are separate prerequisites.

[Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Changes](CHANGELOG.md)
