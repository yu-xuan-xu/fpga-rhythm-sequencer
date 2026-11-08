import cocotb
from cocotb.triggers import RisingEdge

from tm1638_model import TM1638Model


@cocotb.test()
async def protocol_and_key_scan(dut):
    displays = [0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77, 0x88]
    for index, value in enumerate(displays):
        getattr(dut, f"display{index}").value = value
    dut.leds.value = 0xA5
    dut.dio_i.value = 0
    dut.reset.value = 1
    for _ in range(4):
        await RisingEdge(dut.clk)
    dut.reset.value = 0

    expected_keys = 0b0000_1000
    model = TM1638Model(dut, expected_keys)
    task = cocotb.start_soon(model.run())

    for _ in range(6000):
        await RisingEdge(dut.clk)
        if int(dut.keys_valid.value):
            break
    else:
        raise AssertionError("TM1638 scan did not complete")

    # Let the behavioral monitor observe the strobe edge that closes the read frame.
    await RisingEdge(dut.clk)

    assert int(dut.keys.value) == expected_keys
    assert model.transactions[0] == [0x8D]
    assert model.transactions[1] == [0x40]

    display_frame = model.transactions[2]
    assert display_frame[0] == 0xC0
    assert len(display_frame) == 17
    expected_frame = [0xC0]
    for physical_index in range(8):
        expected_frame.append(displays[7 - physical_index])
        expected_frame.append((0xA5 >> (7 - physical_index)) & 1)
    assert display_frame == expected_frame
    assert model.transactions[3] == [0x42]
    task.cancel()
