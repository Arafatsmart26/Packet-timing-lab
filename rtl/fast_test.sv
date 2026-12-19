`timescale 1ns/1ps
module fast_test(input wire clk, rst, output wire [1:0] led);
    reg [27:0] count;
    reg failed;
    wire [255:0] data;
    for (genvar i=0; i<7; i++) begin : pairs
        assign data[i*16+:16] = count[i+:16];
        assign data[128+i*16+:16] = ~count[i+:16];
    end
    assign data[127:112] = 0;
    assign data[255:240] = count[15:0];

    wire valid;
    wire [15:0] result;
    checksum_tree dut(clk, rst, 1'b1, data, valid, result);

    reg [15:0] history [0:6];
    reg [6:0] active;
    always @(posedge clk) begin
        count <= rst ? 0 : count + 1'b1;
        active <= rst ? 0 : {active[5:0], 1'b1};
        history[0] <= (count[15:0] == 0) ? 16'h0000 : ~count[15:0];
        for (integer j=1; j<7; j++) history[j] <= history[j-1];
        if (rst) failed <= 0;
        else if (valid != active[6] || (valid && result != history[6]))
            failed <= 1;
    end
    assign led = {failed, count[27]};
endmodule
