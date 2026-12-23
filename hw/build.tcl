# Baseline Technologies - Versal VMK180 Starter
# Invoked from build/. Only execute the pinned UG1305 VMK180 BD procedure.
proc unique {items what} {
    if {[llength $items] != 1} { error "Expected one $what, got: $items" }
    return [lindex $items 0]
}
proc read_text {path} {
    set f [open $path r]
    set s [read $f]
    close $f
    return $s
}
proc save_text {path text} {
    set f [open $path w]
    puts $f $text
    close $f
}
proc import_bd {} {
    set ref [read_text ref.tcl]
    set start [string first "proc cr_bd_edf_base_pl " $ref]
    set end [string first "# End of cr_bd_edf_base_pl()" $ref]
    if {$start < 0 || $end <= $start} {error "Reference layout changed"}
    set definition [string range $ref $start [expr {$end-1}]]
    if {![info complete $definition]} {error "Incomplete AMD reference"}
    # 2026.2 reports BD 5-216 for the tutorial Clocking Wizard v1 on XCVM1802.
    if {[version -short] eq "2026.2"} {
        unique [get_ipdefs xilinx.com:ip:clk_wizard:2.0] "Clocking Wizard 2.0"
        set definition [string map {xilinx.com:ip:clk_wizard:1.0 xilinx.com:ip:clk_wizard:2.0} $definition]
    }
    uplevel #0 $definition
    set rc [cr_bd_edf_base_pl ""]
    if {$rc ne "" && $rc ne "0"} {error "UG1305 BD generation returned $rc"}
}
proc check_critical {} {
    if {[get_msg_config -count -severity {CRITICAL WARNING}] > 0} {
        error "Critical warnings require review. Inspect the Vivado log."
    }
}
proc verify_timing {report} {
    # The 2026.2 run object has no STATS.WPWS. Use all three routed summary columns.
    if {![regexp {WNS\(ns\)[^\n]*WHS\(ns\)[^\n]*WPWS\(ns\)[^\n]*\n[^\n]*\n([^\n]+)} $report -> row] ||
        [llength $row] != 12 || [string first "All user specified timing constraints are met." $report] < 0} {
        error "Missing or failed timing summary"
    }
    foreach {slack total failures endpoints} $row {
        if {![regexp {^[0-9]+[.][0-9]+$} $slack] || $failures ne "0" || ![string is integer -strict $endpoints] || $endpoints <= 0} {
            error "Timing review required: $row"
        }
    }
}
proc build {variant jobs} {
    set boards [lsort -dictionary [get_board_parts -quiet *:vmk180:part0:*]]
    if {![llength $boards]} {error "VMK180 absent. Install its AMD board files first."}
    set board [lindex $boards end]
    set part [unique [get_parts [get_property PART_NAME $board]] "catalog device"]
    if {![string match -nocase xcvm1802-* $part]} {error "Unexpected target $part"}
    puts "VMK180 | $board | $part | [version -short]"
    save_text $variant.target "[version -short] $board $part"
    create_project vm $variant -part $part
    set_property board_part $board [current_project]
    set_property target_language Verilog [current_project]
    import_bd
    set bd [unique [get_files */edf_base_pl.bd] BD]
    open_bd_design $bd
    foreach ip {CIPS_0 Master_NoC noc_ddr} {unique [get_bd_cells $ip] $ip}
    foreach port {ddr4_dimm1 ddr4_dimm1_sma_clk} {unique [get_bd_intf_ports $port] $port}
    if {$variant eq "led"} {
        source ../pl/attach.tcl
        attach_blink
    }
    validate_bd_design
    save_bd_design
    check_critical
    generate_target all $bd
    set wrapper [unique [make_wrapper -files $bd -top] wrapper]
    add_files -norecurse $wrapper
    set_property top edf_base_pl_wrapper [current_fileset]
    update_compile_order -fileset sources_1
    launch_runs impl_1 -to_step write_device_image -jobs $jobs
    wait_on_run impl_1
    foreach run {synth_1 impl_1} {
        set r [get_runs $run]
        puts "$run [get_property STATUS $r]"
        if {[get_property PROGRESS $r] ne "100%" || ![string match "*Complete*" [get_property STATUS $r]]} {
            error "Run $run did not complete"
        }
    }
    finish_design $variant
}
proc finish_design {variant} {
    open_run impl_1
    report_timing_summary -check_timing_verbose -report_unconstrained -file $variant.timing.rpt
    report_drc -file $variant.drc.rpt
    verify_timing [read_text $variant.timing.rpt]
    if {[llength [get_drc_violations -quiet -filter {SEVERITY == "Error" || SEVERITY == "Critical Warning"}]]} {error "Review DRC violations"}
    if {$variant eq "led"} {check_led_io}
    check_critical
    write_hw_platform -fixed -include_bit -force -file [file normalize $variant.xsa]
    check_critical
    set image [unique [glob -directory [get_property DIRECTORY [get_runs impl_1]] *_wrapper.pdi] PDI]
    file copy $image $variant.pdi
}
if {[catch {build {*}$argv} err opts]} {
    puts stderr [dict get $opts -errorinfo]
    exit 1
}
exit 0
