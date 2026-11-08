import json
from itertools import pairwise
from pathlib import Path

import cocotb
from cocotb.triggers import ReadOnly, RisingEdge
from test_system import wait_scans
from tm1638_model import TM1638Model

TEMPOS = (60, 80, 100, 120, 140, 160)
STATES = ("Idle", "Playing", "Edit")
PATTERNS = ("Rest", "Normal", "Accent")
TRACE = Path("sim_build/demo/frames.json")


def display_bytes(dut):
    return [int(getattr(dut, f"display{index}").value) for index in range(7, -1, -1)]


def frame(dut, caption, duration_ms):
    state = int(dut.state.value)
    beats = int(dut.sig_index.value) + 2
    pattern = int(dut.pattern.value)
    active = None
    if state == 1:
        active = int(dut.beat_count.value)
    elif state == 2:
        active = int(dut.edit_cursor.value)
    return {
        "caption": caption,
        "duration_ms": duration_ms,
        "bpm": TEMPOS[int(dut.bpm_index.value)],
        "beats": beats,
        "state": STATES[state],
        "active": active,
        "pattern": [PATTERNS[(pattern >> (2 * index)) & 3] for index in range(beats)],
        "segments": display_bytes(dut),
    }


async def tap(dut, model, key):
    model.keys = 1 << key
    await wait_scans(dut, 4)
    model.keys = 0
    await wait_scans(dut, 4)


async def capture_serial(dut, model, caption):
    start = len(model.transactions)
    await wait_scans(dut, 2)
    captured = frame(dut, caption, 1800)
    display_frames = [
        txn[1::2]
        for txn in model.transactions[start:]
        if len(txn) == 17 and txn[0] == 0xC0
    ]
    assert display_frames, "no complete TM1638 display frame"
    assert display_frames[-1] == captured["segments"]
    return captured


async def capture_bar(dut):
    captured = []
    pulses = []
    sample_cycle = None
    for cycle in range(2200):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.beat_en.value):
            pulses.append(cycle)
            # sample after the beat counter and display registers advance
            sample_cycle = cycle + 2
        if cycle == sample_cycle and int(dut.beat_count.value) == len(captured):
            beat = len(captured)
            duration = round(60000 / TEMPOS[int(dut.bpm_index.value)])
            observed = frame(dut, f"Playing beat {beat + 1}", duration)
            assert observed["active"] == beat
            expected_display = [0, 0, 0]
            expected_display[beat] = (0xFF, 0x80, 0)[beat]
            assert observed["segments"][4:7] == expected_display
            captured.append(observed)
            if len(captured) == 3:
                assert all(right - left == 360 for left, right in pairwise(pulses))
                dut._log.info(
                    "observed a three beat bar with 360 cycles between beat enables"
                )
                return captured
    raise AssertionError("did not capture a full bar")


@cocotb.test()
async def edit_and_play_a_bar(dut):
    dut.dio_i.value = 0
    dut.reset.value = 1
    for _ in range(4):
        await RisingEdge(dut.clk)
    dut.reset.value = 0
    model = TM1638Model(dut)
    task = cocotb.start_soon(model.run())
    await wait_scans(dut, 4)

    await tap(dut, model, 4)
    assert int(dut.sig_index.value) == 1
    observed = [await capture_serial(dut, model, "Set the meter to 3/4")]

    await tap(dut, model, 3)
    await tap(dut, model, 2)
    assert int(dut.state.value) == 2

    await tap(dut, model, 0)
    await tap(dut, model, 0)
    assert int(dut.pattern.value) & 3 == 2
    observed.append(await capture_serial(dut, model, "Accent the first beat"))

    await tap(dut, model, 1)
    await tap(dut, model, 0)
    assert int(dut.edit_cursor.value) == 1
    assert int(dut.pattern.value) == 0x06
    observed.append(
        await capture_serial(dut, model, "Set beat two and leave beat three silent")
    )

    await tap(dut, model, 2)
    assert int(dut.state.value) == 1
    playback = await capture_bar(dut)
    TRACE.parent.mkdir(parents=True, exist_ok=True)
    TRACE.write_text(json.dumps(observed + playback, indent=2) + "\n")
    dut._log.info("captured %d frames from the rtl demo", len(observed) + len(playback))
    task.cancel()
