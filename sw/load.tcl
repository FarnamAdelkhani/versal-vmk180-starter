# Baseline Technologies - Versal VMK180 Starter
# Volatile JTAG only. Never fall back to an unselected target.
proc select_one {expr} {
    set ids [targets -target-properties -filter $expr]
    if {[llength $ids] != 1} {error "Require exactly one target matching $expr"}
    targets -set -filter $expr
}
proc load_vm {variant} {
    if {$variant ni {hw led}} {error "Unknown image"}
    if {![file isfile $variant.pdi]} {error "No PDI"}
    if {$variant eq "hw" && ![file isfile hello.elf]} {error "No ELF"}
    connect -url tcp:127.0.0.1:3121
    targets
    select_one {name =~ "*vm1802*" || name =~ "*VM1802*"}
    # Both images are complete boot PDIs. Return the confirmed JTAG-boot board to POR first.
    rst -por
    after 3000
    select_one {name =~ "*vm1802*" || name =~ "*VM1802*"}
    puts "Loading $variant.pdi via JTAG"
    device program $variant.pdi
    puts "Returned from device program for $variant.pdi"
    if {$variant eq "hw"} {
        after 1500
        select_one {name =~ "*Cortex-A72*#0"}
        rst -processor
        after 300
        dow hello.elf
        con
    }
    disconnect
}
if {[catch {load_vm {*}$argv} why]} {
    puts stderr $why
    exit 1
}
exit 0
