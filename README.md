# FPGA Rhythm Sequencer

I started this in my digital logic course. I wanted to build a rhythm I could change from the buttons and see on the display. The tricky part was getting each press to count once and each beat to arrive at a predictable time.

## See it run

The [hardware clip](demo/rhythm_hardware_demo.mp4) shows my course prototype. I edit a beat, change the tempo from 100 to 160 BPM, and play the pattern in 3/4 on the TM1638.

![RTL simulation changing the meter, editing the beat pattern, and playing a bar](demo/rhythm_demo.gif)

The v2 simulation changes the meter to 3/4, accents the first beat, sets the second beat to normal, and leaves the third beat silent. It sends button presses over the TM1638 serial interface, checks the serial display bytes during setup, and reads the RTL display outputs for each beat during playback.

Use Python 3.11 to 3.13, Icarus Verilog, and make. Run these commands from a checkout in a path without spaces.

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
make demo
```

The simulation writes the captured frames to `sim_build/demo/frames.json` and renders the GIF from those frames. The small simulation clock parameter makes the run faster. The animation plays the captured bar at the configured 100 BPM.

## How it works

![Rhythm Sequencer data path](docs/rhythm_data_path.svg)

1. **Keep one clock.** The board wrapper supplies 6 MHz. The tempo counter sends a one cycle enable to advance the beat. The state machine restarts the tempo counter on resume so the first interval is a full beat.
2. **Count stable scans.** A button must appear in three complete TM1638 scans. A held button produces one press event, so a long press on Start does not toggle playback again.

The [spec](docs/spec.md) describes the editing rules, including how the cursor wraps when the meter changes.

## Controls

| TM1638 key | Action |
| --- | --- |
| 7 or 6 | Increase or decrease tempo |
| 5 or 4 | Increase or decrease the number of beats |
| 3 | Start or stop |
| 2 | Enter edit or resume playback |
| 1 | Select the next beat slot |
| 0 | Cycle the slot through rest, normal, and accent |

## What I measured

| Run | Result |
| --- | --- |
| [RTL simulation](results/implementation-summary.md#automated-verification) | 100 randomized seeds and 50,000 control events with no remaining mismatches. |
| [iCE40 place and route](results/implementation-summary.md#ice40-up5k-implementation) | 478 of 5,280 logic cells. Closed the 6 MHz constraint with a reported maximum frequency of 35.14 MHz. |
| [Physical validation](docs/hardware-validation.md) | Board checks for v2 are pending. |

Use `make test` for the core, protocol, and system tests. Use `make regress` for the seed sweep. Use `make timing` with Yosys, nextpnr, and IceStorm to rebuild the iCE40 reports. The [verification plan](docs/verification-plan.md) explains what each test checks.
