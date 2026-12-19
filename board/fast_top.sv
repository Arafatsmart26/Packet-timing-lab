`timescale 1ns/1ps
module fast_top(input wire clk, output wire [1:0] led);
    wire feedback, feedback_buf, fast, fast_buf, locked;
    MMCME2_BASE #(.CLKIN1_PERIOD(10.0), .CLKFBOUT_MULT_F(10.0),
                  .DIVCLK_DIVIDE(1), .CLKOUT0_DIVIDE_F(5.0)) pll (
        .CLKIN1(clk), .CLKFBIN(feedback_buf), .CLKFBOUT(feedback),
        .CLKOUT0(fast), .LOCKED(locked), .PWRDWN(1'b0), .RST(1'b0));
    BUFG fb(.I(feedback), .O(feedback_buf));
    BUFG clock_buf(.I(fast), .O(fast_buf));
    (* ASYNC_REG = "TRUE" *) reg [2:0] lock_sync = 0;
    always @(posedge fast_buf) lock_sync <= {lock_sync[1:0], locked};
    fast_test test(fast_buf, !lock_sync[2], led);
endmodule
