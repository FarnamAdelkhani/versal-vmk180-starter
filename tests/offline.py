# Baseline Technologies - Versal VMK180 Starter
"""Offline checks only. Tcl stubs test control flow, not vendor IP or hardware."""
import ast
import tkinter
from pathlib import Path
root = Path(__file__).resolve().parents[1]
ast.parse((root/'sw/build.py').read_text())
t = tkinter.Tcl()
for pattern in ('hw/*.tcl','sw/*.tcl','pl/*.tcl'):
    for path in root.glob(pattern):
        assert t.call('info','complete',path.read_text()), path
hw=(root/'hw/build.tcl').read_text()
t.eval(hw.split('if {[catch {build {*}$argv}')[0])
assert t.call('unique','one','target')=='one'
sample="WNS(ns) WHS(ns) WPWS(ns)\n---\n6.213 0.000 0 30570 0.021 0.000 0 30570 0.000 0.000 0 10013\nAll user specified timing constraints are met."
t.call("verify_timing",sample)
for bad in (sample.replace("0.021","-0.021"),sample.replace("0 10013","1 10013"),""):
    try:
        t.call("verify_timing",bad)
    except tkinter.TclError:
        continue
    raise AssertionError("invalid timing accepted")
ref=root/'build/ref.tcl'
if ref.is_file():
    t.call('cd',str(ref.parent))
    t.eval('proc version {args} {return 2026.2}; proc get_ipdefs {id} {return [list $id]}')
    t.eval('proc unknown {args} {error "No Vivado in offline test"}')
    try:
        t.eval('import_bd')
    except tkinter.TclError as e:
        assert 'No Vivado' in str(e), e
    assert 'clk_wizard:2.0' in t.eval('info body cr_bd_edf_base_pl')
    assert 'Master_NoC' in t.eval('info body cr_bd_edf_base_pl')
loader=(root/'sw/load.tcl').read_text()
t.eval(loader.split('if {[catch {load_vm')[0])
t.eval('''
set calls {}
proc puts {args} {return}
proc targets {args} {
    if {[lindex $args 0] eq "-target-properties"} {return $::found}
    lappend ::calls targets
}
proc file_mock {args} {return 1}
rename file real_file
rename file_mock file
foreach cmd {connect disconnect device rst dow con after} {
    proc $cmd {args} "lappend ::calls $cmd"
}
''')
for matches in ('','a b'):
    t.setvar('found',matches)
    try:
        t.call('load_vm','hw')
        raise AssertionError('accepted ambiguous device')
    except tkinter.TclError as e:
        assert 'exactly one' in str(e)
    assert 'device' not in t.eval('set calls')
t.eval('set found one; set calls {}; load_vm hw')
assert t.eval('set calls')=='connect targets targets rst after targets device after targets rst after dow con disconnect'
t.eval('set calls {}; load_vm led')
assert t.eval('set calls')=='connect targets targets rst after targets device disconnect'
print('PASS Python syntax, Tcl completeness, stubbed JTAG selection and ordering')
