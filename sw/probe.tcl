# Baseline Technologies - Versal VMK180 Starter
if {[catch {
    connect -url tcp:127.0.0.1:3121
    after 2000
    puts [targets]
    foreach f {{name =~ "*vm1802*" || name =~ "*VM1802*"} {name =~ "*Cortex-A72*#0"}} {
        if {[llength [targets -target-properties -filter $f]] != 1} {error "Expected one target for $f"}
    }
    disconnect
} why]} {
    puts stderr $why
    exit 1
}
exit 0
