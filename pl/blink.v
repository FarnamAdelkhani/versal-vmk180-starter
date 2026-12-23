// Baseline Technologies - Versal VMK180 Starter
module blink #(parameter integer HALF_PERIOD = 50_000_000) (
    input wire clk,
    output reg led = 1'b0
);
    localparam integer W = (HALF_PERIOD <= 1) ? 1 : $clog2(HALF_PERIOD);
    reg [W-1:0] count = 0;
    always @(posedge clk) begin
        if (count == HALF_PERIOD - 1) begin
            count <= 0;
            led <= ~led;
        end else begin
            count <= count + 1'b1;
        end
    end
endmodule
