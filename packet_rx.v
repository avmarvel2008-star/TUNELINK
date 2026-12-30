// Self-tuning message receiver: 0x55, type, data, CRC-8
module packet_rx #(parameter CLK_HZ = 1_000_000) (
    input             clk, rst, rx,
    output reg        valid,                 // 1 clock: a good message
    output reg [7:0]  mtype, mdata,
    output reg [15:0] good_count, bad_count, resync_count
);
    localparam [19:0] MAXBIT = CLK_HZ / 4000, MINBIT = CLK_HZ / 25000;
    localparam HUNT = 3'd0, WAIT = 3'd1, START = 3'd2, BITS = 3'd3, STOP = 3'd4;

    reg        rx1, rx2, rx3;
    wire       fall = rx3 & ~rx2, edge_seen = rx3 ^ rx2;
    reg [2:0]  state, index;
    reg [3:0]  edges;
    reg [1:0]  nbyte;
    reg [19:0] count, total, first, bitlen;
    reg [7:0]  shift, crc;
    wire good_gap = count >= first - (first >> 2) && count <= first + (first >> 2);
    wire [19:0] measured = (total + 4) >> 3;

    function [7:0] crc8(input [7:0] c, input [7:0] d);
        integer i;
        begin
            crc8 = c;
            for (i = 7; i >= 0; i = i - 1)
                crc8 = {crc8[6:0], 1'b0} ^ ((crc8[7] ^ d[i]) ? 8'h07 : 8'h00);
        end
    endfunction

    always @(posedge clk) begin
        rx1 <= rx; rx2 <= rx1; rx3 <= rx2;
        valid <= 0;
        if (rst) begin
            rx1 <= 1; rx2 <= 1; rx3 <= 1;
            state <= HUNT; edges <= 0; count <= 0; total <= 0; first <= 0;
            bitlen <= 0; index <= 0; nbyte <= 0; shift <= 0; crc <= 0;
            mtype <= 0; mdata <= 0;
            good_count <= 0; bad_count <= 0; resync_count <= 0;
        end else case (state)
            HUNT: begin                       // measure the bits of 0x55
                count <= count + 1;
                total <= total + 1;
                if (edges == 0) begin
                    if (fall) begin edges <= 1; count <= 1; total <= 1; end
                end else if (edge_seen) begin
                    count <= 1;
                    if (edges == 1 && count >= MINBIT && count <= MAXBIT) begin
                        first <= count; edges <= 2;
                    end else if (edges > 1 && good_gap) begin
                        edges <= edges + 1;
                        if (edges == 8) begin
                            bitlen <= measured;
                            if (bitlen != 0 && (measured > bitlen + (bitlen >> 4) ||
                                measured < bitlen - (bitlen >> 4)))
                                resync_count <= resync_count + 1;
                        end
                        if (edges == 9) begin
                            state <= WAIT; edges <= 0; count <= 0;
                            nbyte <= 0; crc <= 0;
                        end
                    end else begin            // not 0x55: start again
                        edges <= fall ? 4'd1 : 4'd0; total <= 1;
                    end
                end else if (count > MAXBIT + (MAXBIT >> 2)) edges <= 0;
            end
            WAIT: begin                       // wait for the next start bit
                count <= count + 1;
                if (fall) begin state <= START; count <= 0; end
                else if (count > (bitlen << 4)) begin     // incomplete message
                    bad_count <= bad_count + 1; state <= HUNT; count <= 0;
                end
            end
            START:
                if (count >= (bitlen >> 1) - 1) begin
                    count <= 0; index <= 0;
                    state <= rx2 ? WAIT : BITS;
                end else count <= count + 1;
            BITS:
                if (count >= bitlen - 1) begin
                    count <= 0;
                    shift <= {rx2, shift[7:1]};
                    index <= index + 1;
                    if (index == 7) state <= STOP;
                end else count <= count + 1;
            STOP:
                if (count >= bitlen - 1) begin
                    count <= 0;
                    state <= WAIT;
                    nbyte <= nbyte + 1;
                    if (!rx2) begin
                        bad_count <= bad_count + 1; state <= HUNT;
                    end else if (nbyte == 0) begin
                        mtype <= shift; crc <= crc8(8'h00, shift);
                    end else if (nbyte == 1) begin
                        mdata <= shift; crc <= crc8(crc, shift);
                    end else begin
                        state <= HUNT;
                        if (shift == crc) begin
                            valid <= 1; good_count <= good_count + 1;
                        end else bad_count <= bad_count + 1;
                    end
                end else count <= count + 1;
        endcase
    end
endmodule
