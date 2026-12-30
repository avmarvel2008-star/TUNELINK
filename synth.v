// Four voices and a mixer
module synth #(parameter CLK_HZ = 1_000_000) (
    input            clk, rst,
    input            ev_valid, ev_on, release_all,
    input      [2:0] ev_note,
    input      [1:0] wave_sel,
    output reg [7:0] sample
);
    localparam ENV = CLK_HZ / 6400;          // about 10 ms fade
    localparam HOLD = CLK_HZ * 5;            // stuck notes stop after 5 s

    reg [31:0] env_count;
    wire       env_tick = env_count == ENV - 1;
    reg [3:0]  gate;
    reg [2:0]  note [0:3];
    reg [31:0] timer [0:3];
    wire signed [7:0] v [0:3];
    integer i, slot;

    genvar g;
    generate for (g = 0; g < 4; g = g + 1) begin : voices
        voice #(.CLK_HZ(CLK_HZ)) u (.clk(clk), .rst(rst), .gate(gate[g]),
            .env_tick(env_tick), .note(note[g]), .wave_sel(wave_sel), .out(v[g]));
    end endgenerate

    always @(posedge clk) begin
        env_count <= (rst || env_tick) ? 32'd0 : env_count + 1;
        if (rst) begin
            gate <= 0;
            for (i = 0; i < 4; i = i + 1) begin note[i] <= 0; timer[i] <= 0; end
        end else begin
            for (i = 0; i < 4; i = i + 1)
                if (timer[i] != 0) timer[i] <= timer[i] - 1;
                else gate[i] <= 0;

            if (release_all) gate <= 0;
            else if (ev_valid && ev_on) begin
                // same note again, else a free voice, else voice 0
                slot = 0;
                for (i = 3; i >= 0; i = i - 1) if (!gate[i]) slot = i;
                for (i = 0; i < 4; i = i + 1)
                    if (gate[i] && note[i] == ev_note) slot = i;
                gate[slot] <= 1; note[slot] <= ev_note; timer[slot] <= HOLD;
            end else if (ev_valid) begin
                for (i = 0; i < 4; i = i + 1)
                    if (note[i] == ev_note) gate[i] <= 0;
            end
        end
    end

    reg signed [9:0] sum;
    wire signed [9:0] half = sum >>> 1;
    always @(posedge clk) begin
        sum <= v[0] + v[1] + v[2] + v[3];
        if (half > 10'sd127)       sample <= 8'd255;
        else if (half < -10'sd128) sample <= 8'd0;
        else                       sample <= half[7:0] ^ 8'h80;
    end
endmodule
