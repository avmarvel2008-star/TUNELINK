`timescale 1ns/1ns
// Self-checking tests for the pass targets
module tb_check;
    reg clk = 0, rst = 1, rx = 1;
    wire [7:0] sample;
    wire [15:0] good, bad, resync;
    integer fails = 0, i, k, before, crossings;
    reg last;
    integer freq [0:7];

    tunelink2_top dut (.clk(clk), .rst(rst), .rx(rx), .sample(sample),
        .good_count(good), .bad_count(bad), .resync_count(resync));
    always #500 clk = ~clk;
`include "send.vh"

    task check(input ok, input [319:0] name);
        if (ok) $display("PASS: %0s", name);
        else begin $display("FAIL: %0s", name); fails = fails + 1; end
    endtask

    initial begin
        freq[0]=262; freq[1]=294; freq[2]=330; freq[3]=349;
        freq[4]=392; freq[5]=440; freq[6]=494; freq[7]=523;
        repeat (5) @(negedge clk); rst = 0; #1000000;

        // 1. speeds, each with 2% error, first message must be accepted
        for (i = 0; i < 6; i = i + 1) begin
            case (i)
                0: bit_ns = 204166;  1: bit_ns = 212500;
                2: bit_ns = 102083;  3: bit_ns = 106250;
                4: bit_ns = 51042;   5: bit_ns = 53125;
            endcase
            before = good; send_msg(8'd3, 8'd0, -1);
            check(good == before + 1, "message accepted after speed change");
        end

        // 2. 1000 damaged messages, one flipped bit each
        bit_ns = 52083; before = good;
        for (i = 0; i < 1000; i = i + 1) send_msg(8'd1, i % 8, i % 24);
        $display("damaged accepted: %0d, rejected count: %0d", good - before, bad);
        check(good == before && bad == 1000, "no damaged message accepted");

        // 3. pitch of each note, counted over 1 second
        bit_ns = 104167;
        for (k = 0; k < 8; k = k + 1) begin
            send_msg(8'd1, k, -1); #50000000;
            crossings = 0; last = sample[7];
            for (i = 0; i < 1000000; i = i + 1) begin
                @(negedge clk);
                if (sample[7] && !last) crossings = crossings + 1;
                last = sample[7];
            end
            $display("note %0d: %0d Hz (target %0d)", k, crossings, freq[k]);
            check(crossings * 100 >= freq[k] * 99 && crossings * 100 <= freq[k] * 101,
                  "pitch within 1 percent");
            send_msg(8'd2, k, -1); #30000000;
        end

        // 4. four notes together, then a lost note-off
        for (k = 0; k < 4; k = k + 1) send_msg(8'd1, k, -1);
        check(dut.u_synth.gate == 4'b1111, "four voices together");
        #900000000; #900000000; #900000000;
        #900000000; #900000000; #600000000;
        check(dut.u_synth.gate == 0 && sample == 128, "stuck notes released");

        if (fails == 0) $display("ALL TESTS PASSED");
        else $display("%0d TESTS FAILED", fails);
        $finish;
    end
endmodule
