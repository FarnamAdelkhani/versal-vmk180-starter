# Design and extension guide

| Directory | Source of truth |
| --- | --- |
| `hw/` | Vivado Tcl project creation, reference revision and SHA-256, CIPS, NoC and DDR topology |
| `pl/` | Blink RTL, self-checking testbench, pin constraints and block-design integration |
| `sw/` | A72 application, Vitis platform generation and XSDB probe and load scripts |
| `tools/` | Windows inventory, tool discovery, serial capture and output protection |
| `tests/` | Offline parser, timing, serial safety and target-selection checks |
| `install/` | Installer configuration and device selection |
| `build/` | Disposable projects, hardware handoff, binaries, reports and logs |

## Hardware contract

The Tcl entry point resolves the latest exact VMK180 production board part in the installed catalog and checks the device family. Record the board revision in each release. If the definition is missing, use [AMD's board store](https://github.com/Xilinx/XilinxBoardStore/tree/master/boards/Xilinx/vmk180).

The base imports the block-design procedure from the [UG1305 tutorial](https://docs.amd.com/r/en-US/ug1305-versal-embedded-tutorial) at the revision in `hw/reference.ps1`. The reference is 2026.1. For 2026.2 the importer selects Clocking Wizard 2.0 after checking the IP catalog. The digest is verified before Tcl executes. Review the CIPS preset, DDR interfaces, clock frequencies and address assignments when changing the reference.

Keep application-independent PS initialization in the base design. Add new PL peripherals through a dedicated Tcl procedure with explicit clocks, resets, interrupts and address ranges. Keep synthesizable RTL and its tests together by subsystem. Verify the IP catalog, validate the design, then inspect timing, DRC, clock crossings and the final pin report.

## Software contract

The XSA supplies device configuration and memory ranges to Vitis. The `vmk` platform exports a 64-bit standalone domain for `psv_cortexa72_0`. The build replaces the example source while retaining generated startup code, BSP and linker settings. Keep application changes in `sw/`. For additional applications, give each a distinct component name and artifact path. Check ELF load segments against the exported memory map before downloading.

## Board access

The JTAG path selects one matching device, issues POR and reselects the device before loading a full PDI. This avoids a PLM image-header error seen when replacing an active design. The A72 load then selects core 0, resets the processor, downloads the ELF and resumes. Inspect `xsdb.log` or `led-xsdb.log` for programming errors even if the tool exits successfully.

Use [UG1411](https://docs.amd.com/r/en-US/ug1411-vmk180-eval-bd) for physical connections. The LED variant releases the AXI GPIO board mapping and connects the divider to the 100 MHz PL0 clock. GPIO LED 0 uses H34 with LVCMOS18. Verify these against the installed board files when changing revisions.
