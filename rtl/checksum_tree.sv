`timescale 1ns/1ps
// Six-cycle latency. Each stage contains one carry propagation.
module checksum_tree(
    input wire clk, rst, valid_i,
    input wire [255:0] data_i,
    output wire valid_o,
    output reg [15:0] sum_o
);
    reg [255:0] block_q;
    reg [16:0] pairs [0:7];
    reg [17:0] groups [0:3];
    reg [18:0] halves [0:1];
    reg [19:0] total;
    reg [16:0] folded;
    reg [6:0] valid;
    assign valid_o = valid[6];

    integer k;
    always @(posedge clk) begin
        valid <= rst ? 7'b0 : {valid[5:0], valid_i};
        block_q <= data_i;
        for (k=0; k<8; k=k+1)
            pairs[k] <= block_q[32*k+:16] + block_q[32*k+16+:16];
        for (k=0; k<4; k=k+1)
            groups[k] <= pairs[2*k] + pairs[2*k+1];
        for (k=0; k<2; k=k+1)
            halves[k] <= groups[2*k] + groups[2*k+1];
        total <= halves[0] + halves[1];
        folded <= total[15:0] + total[19:16];
        sum_o <= ~(folded[15:0] + folded[16]);
    end
endmodule
