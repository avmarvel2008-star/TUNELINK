`timescale 1ns/1ns
// Demo: chords, record and replay, saved as demo.wav
module tb_system;
    reg clk = 0, rst = 1, rx = 1;
    wire [7:0] sample;
    wire [15:0] good, bad, resync;
    integer f, s;

    tunelink2_top dut (.clk(clk), .rst(rst), .rx(rx), .sample(sample),
        .good_count(good), .bad_count(bad), .resync_count(resync));
    always #500 clk = ~clk;
`include "send.vh"

    task put32(input [31:0] v);
        $fwrite(f, "%c%c%c%c", v[7:0], v[15:8], v[23:16], v[31:24]);
    endtask

    task chord(input [7:0] a, input [7:0] b, input [7:0] c);
        begin
            send_msg(8'd1, a, -1); send_msg(8'd1, b, -1); send_msg(8'd1, c, -1);
            #500000000;
            send_msg(8'd2, a, -1); send_msg(8'd2, b, -1); send_msg(8'd2, c, -1);
            #100000000;
        end
    endtask

    initial begin
        f = $fopen("C:/Verilog_Projects/TuneLink_2.0/demo.wav", "wb");
        if (f == 0) begin $display("ERROR: project folder not found"); $finish; end
        $fwrite(f, "RIFF"); put32(36 + 64000);
        $fwrite(f, "WAVEfmt "); put32(16);
        put32(32'h00010001); put32(8000); put32(8000); put32(32'h00080001);
        $fwrite(f, "data"); put32(64000);
        repeat (5) @(negedge clk); rst = 0;

        fork
            begin
                #2000000;
                send_msg(8'd4, 8'd1, -1);             // record
                chord(0, 2, 4); chord(3, 5, 7); chord(1, 4, 6); chord(0, 4, 7);
                send_msg(8'd4, 8'd2, -1);             // stop
                #300000000;
                send_msg(8'd3, 8'd1, -1);             // triangle sound
                send_msg(8'd1, 8'd6, 9);              // damaged: ignored
                send_msg(8'd4, 8'd3, -1);             // play
            end
            for (s = 0; s < 64000; s = s + 1) begin   // 8 seconds
                #125000; $fwrite(f, "%c", sample);
            end
        join
        $fclose(f);
        $display("good %0d, rejected %0d", good, bad);
        $display("Done: demo.wav saved");
        $finish;
    end
endmodule
