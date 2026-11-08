# Hardware validation checklist

Fill the Result/Evidence columns after programming the UPduino v3. Simulation and P&R results do not substitute for these physical checks.

| Check | Procedure | Result | Evidence |
|---|---|---|---|
| Power-on reset | Power-cycle 20 times; confirm 100 BPM, 4/4, IDLE | Pending | |
| BPM accuracy | Measure 16 intervals at each of six BPM settings | Pending | `results/hardware/bpm_measurements.csv` |
| Start/stop | Repeat 50 press/release cycles; check for phantom steps | Pending | |
| Edit/resume | Repeat 30 cycles; verify a full interval after resume | Pending | |
| Button reliability | Short press, long hold, rapid press, release bounce | Pending | |
| Pattern editing | Exercise rest/normal/accent in every active slot | Pending | |
| Signature wrap | Verify 2/4, 3/4 and 4/4 boundaries | Pending | |
| Live update | Change BPM and signature during playback | Pending | |
| Endurance | Run continuously for at least 30 minutes | Pending | |
| TM1638 capture | Capture strobe/clock/DIO with a logic analyzer | Pending | `results/hardware/tm1638_capture.png` |

Do not mark hardware validation complete or use hardware claims on a resume until this table is filled with physical evidence.
