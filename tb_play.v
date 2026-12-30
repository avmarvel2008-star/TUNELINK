`timescale 1ns/1ns
// Plays the notes in notes.txt and saves mynotes.wav
module tb_play;
    reg clk = 0, rst = 1, rx = 1;
    wire [7:0] sample;
    wire [15:0] good, bad, resync;
    integer f, fin, ch, n, i, j, k, s, steps, total, chord;
    reg [7:0] text [0:255];
    reg [2:0] held [0:3];
    time t0;

    tunelink2_top dut (.clk(clk), .rst(rst), .rx(rx), .sample(sample),
        .good_count(good), .bad_count(bad), .resync_count(resync));
    always #500 clk = ~clk;
`include "send.vh"

    function integer note_of(input [7:0] c);      // -1 if not a note
        case (c)
            "C": note_of = 0;  "D": note_of = 1;  "E": note_of = 2;
            "F": note_of = 3;  "G": note_of = 4;  "A": note_of = 5;
            "B": note_of = 6;  "c": note_of = 7;  default: note_of = -1;
        endcase
    endfunction

    task put32(input [31:0] v);
        $fwrite(f, "%c%c%c%c", v[7:0], v[15:8], v[23:16], v[31:24]);
    endtask

    initial begin
        fin = $fopen("C:/Verilog_Projects/TuneLink_2.0/notes.txt", "r");
        if (fin == 0) begin $display("ERROR: notes.txt not found"); $finish; end
        n = 0; steps = 0; chord = 0;
        ch = $fgetc(fin);
        while (ch != -1 && n < 256) begin
            text[n] = ch; n = n + 1;
            if (ch == "(") begin chord = 1; steps = steps + 1; end
            else if (ch == ")") chord = 0;
            else if (!chord && (note_of(ch) >= 0 || ch == "-")) steps = steps + 1;
            ch = $fgetc(fin);
        end
        $fclose(fin);
        if (steps == 0) begin $display("ERROR: no notes to play"); $finish; end

        total = steps * 4000;                     // 0.5 s per step
        f = $fopen("C:/Verilog_Projects/TuneLink_2.0/mynotes.wav", "wb");
        $fwrite(f, "RIFF"); put32(36 + total);
        $fwrite(f, "WAVEfmt "); put32(16);
        put32(32'h00010001); put32(8000); put32(8000); put32(32'h00080001);
        $fwrite(f, "data"); put32(total);
        repeat (5) @(negedge clk); rst = 0;
        #1000000; t0 = $time;

        fork
            begin
                i = 0;
                for (s = 0; s < steps; s = s + 1) begin
                    k = 0;
                    while (note_of(text[i]) < 0 && text[i] != "(" && text[i] != "-")
                        i = i + 1;
                    if (text[i] == "(") begin
                        i = i + 1;
                        while (i < n && text[i] != ")") begin
                            if (note_of(text[i]) >= 0 && k < 4) begin
                                held[k] = note_of(text[i]); k = k + 1;
                            end
                            i = i + 1;
                        end
                    end else if (note_of(text[i]) >= 0) begin
                        held[0] = note_of(text[i]); k = 1;
                    end
                    i = i + 1;
                    for (j = 0; j < k; j = j + 1) send_msg(8'd1, held[j], -1);
                    #(t0 + s * 500000000 + 400000000 - $time);
                    for (j = 0; j < k; j = j + 1) send_msg(8'd2, held[j], -1);
                    #(t0 + (s + 1) * 500000000 - $time);
                end
            end
            for (ch = 0; ch < total; ch = ch + 1) begin
                #125000; $fwrite(f, "%c", sample);
            end
        join
        $fclose(f);
        $display("Done: %0d steps saved to mynotes.wav", steps);
        $finish;
    end
endmodule
