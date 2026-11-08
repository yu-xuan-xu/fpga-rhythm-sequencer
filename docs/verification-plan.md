# Verification plan

| Requirement | Test/monitor | Acceptance criterion |
|---|---|---|
| Deterministic reset | `reset_and_directed_controls` | All reference-model fields match |
| One advance per tick | core scoreboard + RTL assertion | No missing, duplicate, or wide tick |
| Start/stop phase | `tempo_update_and_display_consistency` | First advance follows a complete interval |
| Glitch-free tempo update | tempo interval measurement | Old interval completes; next uses new BPM |
| Pattern and display consistency | directed display test | Active normal/accent bytes are `0x80`/`0xFF` |
| Legal state and counters | simulation assertions | No illegal state or beat outside signature |
| Key debounce | core and full-system tests | One event per stable physical press |
| TM1638 commands | behavioral protocol model | `0x8x`, `0x40`, `0xC0+16`, `0x42+4` |
| TM1638 bit count | behavioral protocol model | Exactly eight LSB-first bits per byte |
| Integrated serial input | `serial_keys_debounce_and_display_loop` | Serial key scan controls the core correctly |
| Random control ordering | independent Python model/scoreboard | Zero mismatch across all recorded seeds |

Failures record the seed and last 50 actions under `artifacts/failures/`. Re-run with
`SEED=<seed> REGRESSION_RUNS=1 make test-core`.
