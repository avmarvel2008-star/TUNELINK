# TuneLink 2.0

A self-tuning, four-voice music box in Verilog that rejects damaged messages.

## Folders
- `src/`: design (packet_rx, voice, synth, tunelink2_top)
- `sim/`: `tb_check.v` (tests), `tb_system.v` (demo sound), `send.vh`
- `constraints/`: 100 MHz clock
- `demo.wav`: chords, then their replay in a triangle sound

## Messages
`0x55, type, data, CRC-8 (0x07 over type and data)`

| Type | Meaning | Data |
|---|---|---|
| 1 / 2 | Note on / off | 0 to 7 |
| 3 | Sound | 0 sine, 1 triangle, 2 saw |
| 4 | Record control | 1 record, 2 stop, 3 play |

## Tested in Icarus Verilog
- 4800, 9600 and 19200 baud, each with 2% error
- 0 of 1,000 single-bit-damaged messages accepted
- All 8 notes within 1% (single voice, sine)
- 4 voices together; lost note-off released after 5 s

## Vivado 2026.2 implementation (xc7a12ticsg325-1L)
| Item | Result |
|---|---|
| Slice LUTs | 1000 of 8000 (956 logic, 44 memory) |
| Slice registers | 579 |
| Clock constraint | 100 MHz, met |
| Worst setup / hold slack | 1.668 ns / 0.112 ns |

## Play your own notes (Vivado Tcl Console)
    source C:/Verilog_Projects/TuneLink_2.0/play.tcl
    play "CEG-(CEG)c"

## Limitations
- Not yet run on real hardware
- A damaged 0x55 loses the message without counting it
- Timing was run with CLK_HZ at its 1 MHz default and no I/O delays.
  For a board, set CLK_HZ to the board clock, add a DAC or PWM stage,
  and check timing again.
