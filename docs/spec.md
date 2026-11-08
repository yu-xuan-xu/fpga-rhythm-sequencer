# Rhythm v2 behavioral specification

## Reset

- Reset is active high and synchronous inside the application core.
- Reset selects IDLE, 100 BPM, 4/4, beat zero, edit cursor zero, and an all-rest pattern.
- All display, TM1638, key, and tempo state is initialized to a known value.

## Playback

- START in IDLE enters RUNNING at beat zero.
- The first advance occurs after one complete beat interval.
- START in RUNNING stops immediately, returns to IDLE and resets the beat and tempo phase.
- A beat advances exactly once for each one-cycle `beat_en` pulse and wraps at the active signature length.

## Edit mode

- EDIT is entered from RUNNING and pauses beat advancement.
- NEXT advances the edit cursor and wraps at the active signature length.
- CYCLE changes one slot through rest, normal, accent, rest.
- Leaving EDIT preserves the current beat and restarts a complete beat interval.

## Tempo and signature updates

- The available BPM values are 60, 80, 100, 120, 140 and 160.
- A BPM change does not alter the interval already in progress. The new interval is loaded at the next beat boundary.
- Simultaneous up/down events cancel each other.
- Reducing the signature to fewer beats immediately brings an out-of-range beat back to zero.

## Buttons

- TM1638 key bytes are decoded in the system clock domain.
- A key level must be identical for `DEBOUNCE_SCANS` complete scans before it is accepted.
- A stable low-to-high transition emits one system-clock `button_pressed` pulse.
- Holding a key cannot emit another pulse. A stable release is required before another press.

## TM1638 protocol

- Bytes are transferred LSB first and contain exactly eight clock pulses.
- Initialization sends display/brightness and auto-increment commands.
- Each display frame sends address command `0xC0` followed by sixteen display/LED bytes.
- Each key scan sends `0x42`, releases DIO, and reads exactly four bytes.
