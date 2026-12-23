# Baseline Technologies - Versal VMK180 Starter
# Source: XilinxBoardStore 9c239929, vmk180 production 3.1
# board.xml TRI_O index 0 -> part0_pins.xml gpio_led_0 H34 LVCMOS18.
proc attach_blink {} {
    # Replace the external GPIO connection only in the LED variant.
    set port [unique [get_bd_intf_ports gpio_led] gpio_led]
    # Retain the memory map, but release the GPIO board association before detaching it.
    set gpio [unique [get_bd_cells axi_gpio_0] "LED AXI GPIO"]
    if {[get_property CONFIG.GPIO_BOARD_INTERFACE $gpio] ne "gpio_led"} {error "Unexpected GPIO board interface"}
    set_property CONFIG.GPIO_BOARD_INTERFACE Custom $gpio
    delete_bd_objs [get_bd_intf_nets -of_objects $port]
    delete_bd_objs $port
    add_files -norecurse [file normalize ../pl/blink.v]
    update_compile_order -fileset sources_1
    create_bd_cell -type module -reference blink blinker
    set clk [unique [get_bd_pins CIPS_0/pl0_ref_clk] clock]
    set hz [get_property CONFIG.FREQ_HZ $clk]
    if {![string is double -strict $hz] || abs($hz-100000000)>10000} {
        error "Unexpected preset PL0 frequency $hz. Do not change clocks."
    }
    connect_bd_net -net CIPS_0_pl0_ref_clk $clk [get_bd_pins blinker/clk]
    create_bd_port -dir O user_led
    connect_bd_net [get_bd_pins blinker/led] [get_bd_ports user_led]
    add_files -fileset constrs_1 -norecurse [file normalize ../pl/led.xdc]
}
proc check_led_io {} {
    set led [unique [get_ports user_led] LED]
    report_io -file led.io.rpt
    if {[get_property PACKAGE_PIN $led] ne "H34" || [get_property IOSTANDARD $led] ne "LVCMOS18"} {
        error "Unexpected LED assignment"
    }
}
