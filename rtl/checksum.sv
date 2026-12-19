`timescale 1ns/1ps
// One independent 32-byte block per valid cycle.
module checksum #(parameter bit PIPE = 0) (
    input logic clk, rst, valid_i,
    input logic [255:0] data_i,
    output logic valid_o,
    output logic [15:0] sum_o
);
    logic [255:0] block_q;
    logic valid_q;
    always_ff @(posedge clk) begin
        block_q <= data_i;
        valid_q <= valid_i && !rst;
    end

    wire [17:0] groups [0:3];
    for (genvar i=0; i<4; i++) begin : group_sum
        localparam integer B = 64*i;
        assign groups[i] = block_q[B+:16] + block_q[B+16+:16]
                         + block_q[B+32+:16] + block_q[B+48+:16];
    end

    logic [17:0] partial [0:3];
    logic [19:0] total;
    wire [19:0] combined = partial[0] + partial[1] + partial[2] + partial[3];
    logic ready_sum;
    if (PIPE) begin : stages
        logic valid_mid;
        always_ff @(posedge clk) begin
            for (integer j=0; j<4; j++) partial[j] <= groups[j];
            total <= combined;
            valid_mid <= valid_q && !rst;
            ready_sum <= valid_mid && !rst;
        end
    end else begin : bypass
        for (genvar j=0; j<4; j++) assign partial[j] = groups[j];
        assign total = combined;
        assign ready_sum = valid_q;
    end

    // A first end-around carry can still overflow by one bit.
    wire [16:0] folded = total[15:0] + total[19:16];
    always_ff @(posedge clk) begin
        sum_o <= ~(folded[15:0] + folded[16]);
        valid_o <= ready_sum && !rst;
    end
endmodule
