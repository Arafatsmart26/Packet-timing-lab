`timescale 1ns/1ps
module checksum_tb;
    bit clk;
    always #5 clk = ~clk;
    wire [1:0] led;
    basys3 board(clk, led);
    logic rst, en, vf, vp;
    logic [255:0] data;
    logic [15:0] sf, sp;
    checksum #(.PIPE(0)) flat(clk, rst, en, data, vf, sf);
    checksum #(.PIPE(1)) pipe(clk, rst, en, data, vp, sp);

    // Independent serial reference: fold after every word.
    function automatic [15:0] reference(input logic [255:0] d);
        integer acc;
        acc = 0;
        for (integer k=0; k<16; k++) begin
            acc = acc + d[k*16+:16];
            if (acc > 65535) acc = acc - 65535;
        end
        return ~acc[15:0];
    endfunction

    bit [3:0] valid;
    logic [15:0] expected [0:3];
    integer nf=0, np=0;
    task automatic tick(input bit reset, send, input logic [255:0] d);
        rst = reset;
        en = send;
        data = d;
        @(posedge clk);
        valid = reset ? 0 : {valid[2:0],send};
        for (integer j=3; j>0; j--) expected[j] = expected[j-1];
        expected[0] = reference(d);
        @(negedge clk);
        if (vf !== valid[1] || vp !== valid[3])
            $fatal(1,"valid mismatch at %t",$time);
        if (vf) begin
            if (sf !== expected[1]) $fatal(1,"flat mismatch at %t",$time);
            nf++;
        end
        if (vp) begin
            if (sp !== expected[3]) $fatal(1,"pipe mismatch at %t",$time);
            np++;
        end
    endtask

    logic [255:0] sample;
    integer seed = 42;
    initial begin
        tick(1,0,0);
        tick(0,1,'0);
        tick(0,1,'1);
        tick(0,1,48'hffff_ffff_0001);
        if (reference(64'h0001_f203_f4f5_f6f7) !== 16'h220d) $fatal(1,"reference");
        tick(0,1,64'h0001_f203_f4f5_f6f7);
        for (integer i=0; i<10000; i++) begin
            for (integer w=0; w<8; w++) sample[32*w+:32] = $random(seed);
            tick(i%257==256, i%7!=0, sample);
        end
        repeat (4) tick(0,0,0);
        // Include wraparound, where the complementary pairs sum to negative zero.
        repeat (65540) @(negedge clk);
        if (led[1] !== 0 || board.valid !== 1) $fatal(1,"board self-test");
        $display("PASS flat=%0d pipe=%0d board=ok",nf,np);
        $finish;
    end
endmodule
