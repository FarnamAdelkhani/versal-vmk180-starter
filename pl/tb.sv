// Baseline Technologies - Versal VMK180 Starter
`timescale 1ns/1ps
module tb;
    reg clk = 0;
    wire a, b;
    blink #(.HALF_PERIOD(5)) slow(clk, a);
    blink #(.HALF_PERIOD(1)) fast(clk, b);
    always #5 clk = ~clk;
    integer n;
    initial begin
        for (n=1; n<=40; n=n+1) begin
            @(negedge clk);
            if (a !== ((n / 5) % 2) || b !== (n % 2))
                $fatal(1, "Unexpected output at cycle %0d", n);
        end
        $display("BLINK_PASS");
        $finish;
    end
endmodule
