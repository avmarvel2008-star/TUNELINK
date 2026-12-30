// One instrument voice: oscillator plus fade-in / fade-out
module voice #(parameter CLK_HZ = 1_000_000) (
    input                   clk, rst, gate, env_tick,
    input      [2:0]        note,
    input      [1:0]        wave_sel,       // 0 sine, 1 triangle, 2 saw
    output reg signed [7:0] out
);
    localparam [63:0] ONE = 64'h1_0000_0000;
    reg [31:0] phase, step;
    reg [5:0]  level;
    reg signed [7:0] wave, sine;

    always @(*)
        case (note)
            3'd0: step = 262 * ONE / CLK_HZ;
            3'd1: step = 294 * ONE / CLK_HZ;
            3'd2: step = 330 * ONE / CLK_HZ;
            3'd3: step = 349 * ONE / CLK_HZ;
            3'd4: step = 392 * ONE / CLK_HZ;
            3'd5: step = 440 * ONE / CLK_HZ;
            3'd6: step = 494 * ONE / CLK_HZ;
            3'd7: step = 523 * ONE / CLK_HZ;
        endcase

    always @(*)
        case (phase[31:27])
            5'd0: sine = 8'sd0; 5'd1: sine = 8'sd12; 5'd2: sine = 8'sd24; 5'd3: sine = 8'sd35;
            5'd4: sine = 8'sd45; 5'd5: sine = 8'sd52; 5'd6: sine = 8'sd58; 5'd7: sine = 8'sd62;
            5'd8: sine = 8'sd63; 5'd9: sine = 8'sd62; 5'd10: sine = 8'sd58; 5'd11: sine = 8'sd52;
            5'd12: sine = 8'sd45; 5'd13: sine = 8'sd35; 5'd14: sine = 8'sd24; 5'd15: sine = 8'sd12;
            5'd16: sine = 8'sd0; 5'd17: sine = -8'sd12; 5'd18: sine = -8'sd24; 5'd19: sine = -8'sd35;
            5'd20: sine = -8'sd45; 5'd21: sine = -8'sd52; 5'd22: sine = -8'sd58; 5'd23: sine = -8'sd62;
            5'd24: sine = -8'sd63; 5'd25: sine = -8'sd62; 5'd26: sine = -8'sd58; 5'd27: sine = -8'sd52;
            5'd28: sine = -8'sd45; 5'd29: sine = -8'sd35; 5'd30: sine = -8'sd24; 5'd31: sine = -8'sd12;
        endcase

    wire [6:0] up = phase[31] ? ~phase[30:24] : phase[30:24];
    always @(*)
        case (wave_sel)
            2'd1:    wave = $signed({1'b0, up}) - 8'sd64;
            2'd2:    wave = $signed({1'b0, phase[31:25]}) - 8'sd64;
            default: wave = sine;
        endcase

    wire signed [14:0] scaled = wave * $signed({1'b0, level});

    always @(posedge clk)
        if (rst) begin
            phase <= 0; level <= 0; out <= 0;
        end else begin
            phase <= (level == 0 && !gate) ? 32'd0 : phase + step;
            if (env_tick) begin
                if (gate && level != 6'd63) level <= level + 1;
                else if (!gate && level != 0) level <= level - 1;
            end
            out <= scaled >>> 6;
        end
endmodule
