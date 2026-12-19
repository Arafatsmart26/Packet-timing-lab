`timescale 1ns/1ps
// Seven complementary word pairs each contribute 0xffff.
// The remaining two words are zero and a sweeping 16-bit count.
module basys3(input logic clk, output wire [1:0] led);
    logic [26:0] count = 0;
    logic startup = 1, failed = 0;
    wire [255:0] block_data;
    for (genvar i=0; i<7; i++) begin : pairs
        localparam integer B = 16*i;
        assign block_data[B+:16] = count[i+:16];
        assign block_data[128+B+:16] = ~count[i+:16];
    end
    assign block_data[127:112] = 0;
    assign block_data[255:240] = count[15:0];

    wire valid;
    wire [15:0] result;
    checksum #(.PIPE(1)) dut(clk, startup, 1'b1, block_data, valid, result);

    logic [15:0] history [0:3];
    logic [3:0] active = 0;
    always_ff @(posedge clk) begin
        startup <= 0;
        count <= count + 1;
        active <= {active[2:0], !startup};
        history[0] <= (count[15:0] == 0) ? 16'h0000 : ~count[15:0];
        for (integer j=1; j<4; j++) history[j] <= history[j-1];
        if (!startup && (valid != active[3] || (valid && result != history[3])))
            failed <= 1;
    end
    assign led = {failed, count[26]};
endmodule
