// TuneLink 2.0 top level: messages, record/play and synthesiser
// Types: 1 note on, 2 note off, 3 sound, 4 record control (1 rec, 2 stop, 3 play)
module tunelink2_top #(parameter CLK_HZ = 1_000_000) (
    input         clk, rst, rx,
    output [7:0]  sample,
    output [15:0] good_count, bad_count, resync_count
);
    localparam TICK = CLK_HZ / 100;          // 10 ms
    localparam NORMAL = 2'd0, RECORD = 2'd1, PLAY = 2'd2;

    wire       valid;
    wire [7:0] mtype, mdata;
    packet_rx #(.CLK_HZ(CLK_HZ)) u_rx (.clk(clk), .rst(rst), .rx(rx),
        .valid(valid), .mtype(mtype), .mdata(mdata), .good_count(good_count),
        .bad_count(bad_count), .resync_count(resync_count));

    reg       ev_valid, ev_on, release_all;
    reg [2:0] ev_note;
    reg [1:0] wave_sel, mode;
    synth #(.CLK_HZ(CLK_HZ)) u_synth (.clk(clk), .rst(rst), .ev_valid(ev_valid),
        .ev_on(ev_on), .release_all(release_all), .ev_note(ev_note),
        .wave_sel(wave_sel), .sample(sample));

    reg [15:0] memory [0:127];       // {gap in 10 ms, on/off, note}
    reg [7:0]  length, pos;
    reg [11:0] gap;
    reg [31:0] tcount;
    wire [15:0] entry = memory[pos[6:0]];
    wire is_note = valid && (mtype == 1 || mtype == 2) && mdata < 8;
    wire control = valid && mtype == 4;

    always @(posedge clk) begin
        ev_valid <= 0; release_all <= 0;
        if (tcount == TICK - 1) begin
            tcount <= 0;
            if (gap != 12'hFFF) gap <= gap + 1;
        end else tcount <= tcount + 1;

        if (rst) begin
            mode <= NORMAL; wave_sel <= 0; length <= 0; pos <= 0;
            gap <= 0; tcount <= 0; ev_on <= 0; ev_note <= 0;
        end else begin
            if (valid && mtype == 3 && mdata < 3) wave_sel <= mdata[1:0];
            if (control && mdata == 1) begin
                mode <= RECORD; length <= 0; release_all <= 1;
            end else if (control && mdata == 2) begin
                mode <= NORMAL; release_all <= 1;
            end else if (control && mdata == 3 && length != 0) begin
                mode <= PLAY; pos <= 0; gap <= 0; tcount <= 0; release_all <= 1;
            end else if (mode == PLAY) begin
                if (pos == length) begin
                    mode <= NORMAL; release_all <= 1;
                end else if (gap >= entry[15:4]) begin
                    ev_valid <= 1; ev_on <= entry[3]; ev_note <= entry[2:0];
                    pos <= pos + 1; gap <= 0; tcount <= 0;
                end
            end else if (is_note) begin
                ev_valid <= 1; ev_on <= mtype == 1; ev_note <= mdata[2:0];
                if (mode == RECORD && length < 128) begin
                    memory[length[6:0]] <=
                        {length == 0 ? 12'd0 : gap, mtype == 1, mdata[2:0]};
                    length <= length + 1;
                    gap <= 0; tcount <= 0;
                end
            end
        end
    end
endmodule
