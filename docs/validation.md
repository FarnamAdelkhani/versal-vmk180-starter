# VMK180 reference run

Verified on 2026-12-22 using Windows 11 Pro 26H2, AMD Vivado and Vitis 2026.2 build 6713330. This host release was outside the published Windows support list at installation. The board catalog selected `xilinx.com:vmk180:part0:3.3` and `xcvm1802-vsva2197-2MP-e-S`.

Both routed designs met the specified timing constraints with no unconstrained internal endpoints. Each reported six DRC warnings, two AVALXA-272, three PDCN-1569 and one RTSTAT-10. No critical warnings remained. The base design has six switch and button inputs and four LED outputs without external delay constraints. Reassess these constraints before repurposing the pins.

Review BD 41-2670 and BD 41-4000 before using additional AXI paths or high DDR windows. The tested ELF occupied DDR_LOW_0 from 0x0 through 0x303BF. No high memory region was exercised.

## Observed results

- A clean local checkout produced the base PDI, XSA and AArch64 ELF. The original export contained a byte-identical copy of the routed PDI.
- The JTAG probe matched one XCVM1802 and one A72 core 0. UART0 at 0xFF000000 printed `Hello World from VMK180 | Cortex-A72 core 0` on COM6. The capture began before JTAG programming. Port assignments vary.
- XSim reported `BLINK_PASS`. The implemented LED port matched H34 LVCMOS18. The operator observed blinking at the user LED cluster beside the DIMM. Frequency was not instrumented.
- The first A72 run used a cold board. The subsequent full-image reset sequence was verified with the LED load. Repeat both hardware checks after changing the loader.

These checks cover bring-up. They do not qualify DDR across its full range, establish production timing margins or test persistent boot.
