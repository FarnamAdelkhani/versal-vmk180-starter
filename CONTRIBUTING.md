# Contributing

Keep changes small enough to review independently. Explain the engineering problem, the proposed change and how another engineer can reproduce your result.

## Before submitting

1. Run `.\vm.cmd test` from a fresh checkout. These checks do not require AMD tools or hardware.
2. For RTL changes, run `.\vm.cmd sim` and extend the self-checking testbench. For platform changes, rebuild hardware and software from clean output. Check timing, DRC and the address map.
3. Identify the tool version, board revision and tests performed. Distinguish simulation from physical observation. If you lack hardware, say what still needs testing.
4. Inspect the staged diff. Exclude generated IP, binaries, license files, identifiers and raw logs. Preserve third-party notices and explain any dependency or digest changes.

Do not add persistent programming, change board power settings or relax target-selection safeguards as part of unrelated changes. Discuss such changes with maintainers first.

Submit only material you have permission to contribute. Unless explicitly stated otherwise, contributions are offered under Apache License 2.0. See [security reporting](SECURITY.md) for sensitive findings.
