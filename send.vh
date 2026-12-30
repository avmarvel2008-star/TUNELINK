// Shared sender: included inside the testbenches
    integer bit_ns = 104167;                  // 9600 baud

    function [7:0] crc8(input [15:0] m);
        integer i;
        begin
            crc8 = 0;
            for (i = 15; i >= 0; i = i - 1)
                crc8 = {crc8[6:0], 1'b0} ^ ((crc8[7] ^ m[i]) ? 8'h07 : 8'h00);
        end
    endfunction

    task send_byte(input [7:0] ch);
        integer i;
        begin
            rx = 0; #(bit_ns);
            for (i = 0; i < 8; i = i + 1) begin rx = ch[i]; #(bit_ns); end
            rx = 1; #(bit_ns);
        end
    endtask

    // flip = which bit of {type, data, crc} to damage, or -1 for none
    task send_msg(input [7:0] t, input [7:0] d, input integer flip);
        reg [23:0] m;
        begin
            m = {t, d, crc8({t, d})};
            if (flip >= 0) m[flip] = ~m[flip];
            send_byte(8'h55);
            send_byte(m[23:16]); send_byte(m[15:8]); send_byte(m[7:0]);
            #(3 * bit_ns);
        end
    endtask
