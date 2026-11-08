# Implementation results

## Automated verification

- Directed cocotb core tests: reset/control, debounce/single pulse, tempo/display consistency
- Independent Python reference model and ordered scoreboard
- TM1638 behavioral model checking commands, LSB-first data, byte count, display frame, key scan and DIO direction
- Full-system serial-key-to-sequencer integration test
- Random regression: 100 reproducible seeds × 500 actions = 50,000 randomized control events
- Result: zero remaining scoreboard or protocol mismatches

The regression exposed and reproduced an edit-cursor boundary defect when reducing the time signature. The RTL now clamps both beat and edit cursor against the new signature in the update cycle.

## iCE40 UP5K implementation

| Metric | v1 baseline | Rhythm v2 |
|---|---:|---:|
| Logic cells after P&R | 365 / 5,280 (6%) | 478 / 5,280 (9%) |
| LUT4 after synthesis | 288 | 368 |
| Flip-flops after synthesis | 165 | 203 |
| BRAM | 0 | 0 |
| Final maximum clock frequency | 54.88 MHz | 35.14 MHz |
| Required clock frequency | 6.00 MHz | 6.00 MHz |
| Timing result | PASS | PASS |

Rhythm v2 retains more than 5.8× frequency margin over the required 6 MHz system clock while adding protocol state, deterministic control events, debounce state and explicit initialization.

## Tempo quantization at 6 MHz

| Target BPM | Cycles per beat | Timing error |
|---:|---:|---:|
| 60 | 6,000,000 | 0% |
| 80 | 4,500,000 | 0% |
| 100 | 3,600,000 | 0% |
| 120 | 3,000,000 | 0% |
| 140 | 2,571,429 | less than 0.00002% |
| 160 | 2,250,000 | 0% |

These are implementation and simulation results. Physical UPduino/TM1638 validation remains explicitly tracked in `docs/hardware-validation.md`.
