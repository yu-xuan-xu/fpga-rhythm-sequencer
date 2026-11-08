from cocotb.triggers import RisingEdge


def key_scan_bytes(keys):
    return [
        ((keys >> 7) & 1) | (((keys >> 3) & 1) << 4),
        ((keys >> 6) & 1) | (((keys >> 2) & 1) << 4),
        ((keys >> 5) & 1) | (((keys >> 1) & 1) << 4),
        ((keys >> 4) & 1) | (((keys >> 0) & 1) << 4),
    ]


class TM1638Model:
    def __init__(self, dut, keys=0):
        self.dut = dut
        self.keys = keys
        self.transactions = []
        self.current = []
        self.write_value = 0
        self.bit_index = 0
        self.read_index = 0
        self.last_clock = 0
        self.last_strobe = 1

    async def run(self):
        self.dut.dio_i.value = 0
        while True:
            await RisingEdge(self.dut.clk)
            strobe = int(self.dut.tm_strobe.value)
            clock = int(self.dut.tm_clock.value)
            oe = int(self.dut.dio_oe.value)

            if not strobe and not oe:
                read_bytes = key_scan_bytes(self.keys)
                value = read_bytes[min(self.read_index, 3)]
                self.dut.dio_i.value = (value >> self.bit_index) & 1

            if self.last_clock == 0 and clock == 1 and not strobe:
                if oe:
                    self.write_value |= int(self.dut.dio_o.value) << self.bit_index
                self.bit_index += 1
                if self.bit_index == 8:
                    if oe:
                        self.current.append(self.write_value)
                        self.write_value = 0
                    else:
                        self.read_index += 1
                    self.bit_index = 0

            if self.last_strobe == 0 and strobe == 1:
                assert self.bit_index == 0, "strobe ended in the middle of a byte"
                if self.current:
                    self.transactions.append(self.current)
                self.current = []
                self.write_value = 0
                self.read_index = 0

            self.last_clock = clock
            self.last_strobe = strobe
