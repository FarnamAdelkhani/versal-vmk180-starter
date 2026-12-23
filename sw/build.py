# Baseline Technologies - Versal VMK180 Starter
"""Use the Vitis Unified IDE Python interpreter, not system Python."""
from pathlib import Path
import shutil
import vitis

root = Path(__file__).resolve().parents[1]
out = root / "build"
ws = out / "vws"
if ws.exists():
    raise RuntimeError("Existing workspace. Archive output and run clean first.")
cpu = "psv_cortexa72_0"
domain = "standalone_" + cpu
client = vitis.create_client()
try:
    client.set_workspace(path=ws.as_posix())
    platform = client.create_platform_component(
        name="vmk", hw_design=(out / "hw.xsa").as_posix(), cpu=cpu,
        os="standalone", domain_name=domain, architecture="64-bit")
    platform.build()
    xpfm = ws / "vmk/export/vmk/vmk.xpfm"
    if not xpfm.is_file():
        raise RuntimeError("No exported platform. Check Vitis logs.")
    app = client.create_app_component(name="hello", platform=xpfm.as_posix(),
                                      domain=domain, template="hello_world")
    # Keep AMD platform initialization and BSP-selected UART. Replace only its demo.
    candidates = list((ws / "hello/src").rglob("helloworld.c"))
    if len(candidates) != 1:
        raise RuntimeError("Inspect this release's hello_world template layout.")
    shutil.copyfile(root / "sw/hello.c", candidates[0])
    app.build()
    elfs = list((ws / "hello").rglob("hello.elf"))
    if len(elfs) != 1 or elfs[0].read_bytes()[:6] != b"\x7fELF\x02\x01":
        raise RuntimeError("Expected one 64-bit little-endian application ELF")
    if elfs[0].read_bytes()[18:20] != b"\xb7\x00":
        raise RuntimeError("Expected AArch64")
    shutil.copyfile(elfs[0], out / "hello.elf")
finally:
    vitis.dispose()
