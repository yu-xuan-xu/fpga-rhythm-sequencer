import cocotb
from cocotb.triggers import RisingEdge

from tm1638_model import TM1638Model


async def wait_scans(dut, count, timeout=20000):
    seen = 0
    for _ in range(timeout):
        await RisingEdge(dut.clk)
        if int(dut.keys_valid.value):
            seen += 1
            if seen == count:
                await RisingEdge(dut.clk)
                await RisingEdge(dut.clk)
                return
    raise AssertionError(f"only observed {seen}/{count} key scans")


@cocotb.test()
async def serial_keys_debounce_and_display_loop(dut):
    dut.dio_i.value = 0
    dut.reset.value = 1
    for _ in range(4):
        await RisingEdge(dut.clk)
    dut.reset.value = 0

    model = TM1638Model(dut, 1 << 3)
    task = cocotb.start_soon(model.run())
    # START must be stable for three complete TM1638 scans.
    await wait_scans(dut, 2)
    assert int(dut.state.value) == 0
    await wait_scans(dut, 1)
    assert int(dut.state.value) == 1, (
        f"keys={int(dut.keys.value):02x} "
        f"debounced={int(dut.core.debounced_keys.value):02x} "
        f"pressed={int(dut.button_pressed.value):02x}"
    )

    # Holding the same physical key across scans must not retrigger START/STOP.
    await wait_scans(dut, 5)
    assert int(dut.state.value) == 1

    model.keys = 0
    await wait_scans(dut, 4)
    model.keys = 1 << 3
    await wait_scans(dut, 4)
    assert int(dut.state.value) == 0

    assert any(frame and frame[0] == 0xC0 and len(frame) == 17
               for frame in model.transactions)
    task.cancel()
