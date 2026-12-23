# Security reporting

Report unsafe JTAG selection, unintended device writes, credential exposure and build dependency issues privately. Use the repository's **Security → Report a vulnerability** form when available. If unavailable, contact a Baseline Technologies maintainer privately to arrange a secure channel. Do not put sensitive details in a public issue.

Include the affected revision, tool versions, expected and observed behavior, and minimal steps to reproduce. Use synthetic identifiers. Omit license contents, credentials, customer designs and raw hardware logs.

## Running the starter

Review scripts before running them, especially changes to the pinned AMD dependency and elevated installation commands. Use a normal user session for builds. Keep the hardware server on loopback. Disconnect unrelated debug probes and verify the target before either load command. Both commands reset the connected device.

No long-term support period is promised for prereleases.
