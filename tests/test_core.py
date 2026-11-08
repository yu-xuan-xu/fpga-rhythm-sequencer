import json
import os
import random
from pathlib import Path

import cocotb
from cocotb.triggers import RisingEdge
from cocotb.utils import get_sim_time

from reference_model import EDIT, IDLE, RUNNING, RhythmModel, check_model


async def clocks(dut, count=1):
    for _ in range(count):
        await RisingEdge(dut.clk)


async def apply_reset(dut):
    dut.raw_keys.value = 0
    dut.keys_valid.value = 0
    dut.reset.value = 1
    await clocks(dut, 3)
    dut.reset.value = 0
    await clocks(dut, 2)


async def scan(dut, value):
    dut.raw_keys.value = value
    dut.keys_valid.value = 1
    await RisingEdge(dut.clk)
    dut.keys_valid.value = 0
    await clocks(dut, 2)


async def press(dut, key):
    await scan(dut, 1 << key)
    await scan(dut, 0)


async def wait_for_tick(dut, timeout=700):
    for _ in range(timeout):
        await RisingEdge(dut.clk)
        if int(dut.beat_en.value):
            await RisingEdge(dut.clk)
            return
    raise AssertionError("tempo tick timeout")


async def tick_time(dut, timeout=700):
    for _ in range(timeout):
        await RisingEdge(dut.clk)
        if int(dut.beat_en.value):
            return int(get_sim_time("ns"))
    raise AssertionError("tempo tick timeout")


@cocotb.test()
async def reset_and_directed_controls(dut):
    model = RhythmModel()
    await apply_reset(dut)
    check_model(dut, model, "reset")

    for key in (7, 7, 7, 7, 6, 4, 4, 5):
        model.press(key)
        await press(dut, key)
        check_model(dut, model, f"key {key}")

    model.press(3)
    await press(dut, 3)
    check_model(dut, model, "start")
    assert model.state == RUNNING

    for index in range(5):
        await wait_for_tick(dut)
        model.tick()
        check_model(dut, model, f"tick {index}")

    model.press(2)
    await press(dut, 2)
    check_model(dut, model, "enter edit")
    assert model.state == EDIT

    for key in (0, 0, 1, 0, 1, 0, 0):
        model.press(key)
        await press(dut, key)
        check_model(dut, model, f"edit key {key}")

    model.press(2)
    await press(dut, 2)
    check_model(dut, model, "resume")

    model.press(3)
    await press(dut, 3)
    check_model(dut, model, "stop")
    assert model.state == IDLE


@cocotb.test()
async def button_debounce_and_single_pulse(dut):
    await apply_reset(dut)

    # A held key produces one event even when reported in many scans.
    for _ in range(8):
        await scan(dut, 1 << 3)
    assert int(dut.state.value) == RUNNING

    for _ in range(4):
        await scan(dut, 0)
    await press(dut, 3)
    assert int(dut.state.value) == IDLE


@cocotb.test()
async def tempo_update_and_display_consistency(dut):
    await apply_reset(dut)
    assert int(dut.display7.value) == 0x06  # 100 BPM hundreds digit
    assert int(dut.display6.value) == 0x3F
    assert int(dut.display5.value) == 0x3F
    assert int(dut.display4.value) == 0x5B  # signature index 2

    await press(dut, 3)  # RUNNING at beat zero
    first = await tick_time(dut)
    second = await tick_time(dut)
    assert (second - first) // 2 == 360

    await clocks(dut, 100)
    await press(dut, 7)  # 100 -> 120 BPM during the active interval
    third = await tick_time(dut)
    fourth = await tick_time(dut)
    assert (third - second) // 2 == 360, "current interval changed mid-beat"
    assert (fourth - third) // 2 == 300, "new tempo not applied at beat boundary"

    await press(dut, 2)  # EDIT
    await press(dut, 0)  # slot 0 normal
    await press(dut, 1)  # cursor slot 1
    await press(dut, 0)
    await press(dut, 0)  # slot 1 accent
    await press(dut, 2)  # resume at current beat, full interval restart
    await clocks(dut, 2)

    # Stop/start guarantees beat zero, whose normal pattern is represented by dot.
    await press(dut, 3)
    await press(dut, 3)
    await clocks(dut, 2)
    assert int(dut.beat_count.value) == 0
    assert int(dut.display3.value) == 0x80
    await wait_for_tick(dut)
    await clocks(dut, 2)
    assert int(dut.beat_count.value) == 1
    assert int(dut.display2.value) == 0xFF


@cocotb.test()
async def randomized_scoreboard(dut):
    base_seed = int(os.getenv("SEED", "2600"))
    runs = int(os.getenv("REGRESSION_RUNS", "1"))
    events = int(os.getenv("RANDOM_EVENTS", "300"))
    result_dir = Path(os.getenv("RHYTHM_RESULTS_DIR", "sim_build/core"))
    result_dir.mkdir(parents=True, exist_ok=True)
    completed = []

    for run in range(runs):
        seed = base_seed + run
        rng = random.Random(seed)
        model = RhythmModel()
        history = []
        await apply_reset(dut)

        try:
            for index in range(events):
                if model.state == RUNNING and rng.random() < 0.18:
                    await wait_for_tick(dut)
                    model.tick()
                    action = "tick"
                elif rng.random() < 0.04:
                    await apply_reset(dut)
                    model.reset()
                    action = "reset"
                else:
                    key = rng.randrange(8)
                    model.press(key)
                    await press(dut, key)
                    action = f"key:{key}"
                history.append(action)
                check_model(dut, model, f"seed={seed} event={index} action={action}")
        except Exception:
            failure_dir = Path("artifacts/failures/randomized_scoreboard") / f"seed_{seed}"
            failure_dir.mkdir(parents=True, exist_ok=True)
            (failure_dir / "failure.json").write_text(
                json.dumps({"seed": seed, "history": history[-50:]}, indent=2)
            )
            raise
        completed.append(seed)

    (result_dir / "regression_summary.json").write_text(
        json.dumps({
            "base_seed": base_seed,
            "runs": runs,
            "events_per_run": events,
            "total_events": runs * events,
            "completed_seeds": completed,
            "status": "PASS",
        }, indent=2)
    )
