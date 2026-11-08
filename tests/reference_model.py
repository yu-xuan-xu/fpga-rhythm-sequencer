from dataclasses import dataclass, field


IDLE = 0
RUNNING = 1
EDIT = 2
ACTIVE_BEATS = (2, 3, 4)


@dataclass
class RhythmModel:
    state: int = IDLE
    bpm_index: int = 2
    sig_index: int = 2
    beat_count: int = 0
    edit_cursor: int = 0
    slots: list[int] = field(default_factory=lambda: [0, 0, 0, 0])

    @property
    def pattern(self) -> int:
        return sum(value << (2 * index) for index, value in enumerate(self.slots))

    def reset(self) -> None:
        self.state = IDLE
        self.bpm_index = 2
        self.sig_index = 2
        self.beat_count = 0
        self.edit_cursor = 0
        self.slots = [0, 0, 0, 0]

    def press(self, key: int) -> None:
        if key == 7:
            self.bpm_index = min(5, self.bpm_index + 1)
        elif key == 6:
            self.bpm_index = max(0, self.bpm_index - 1)
        elif key == 5:
            self.sig_index = min(2, self.sig_index + 1)
        elif key == 4:
            self.sig_index = max(0, self.sig_index - 1)
            if self.beat_count >= ACTIVE_BEATS[self.sig_index]:
                self.beat_count = 0
            if self.edit_cursor >= ACTIVE_BEATS[self.sig_index]:
                self.edit_cursor = 0
        elif key == 3:
            if self.state == IDLE:
                self.state = RUNNING
            elif self.state == RUNNING:
                self.state = IDLE
                self.beat_count = 0
        elif key == 2:
            if self.state == RUNNING:
                self.state = EDIT
            elif self.state == EDIT:
                self.state = RUNNING
        elif key == 1 and self.state == EDIT:
            self.edit_cursor = (self.edit_cursor + 1) % ACTIVE_BEATS[self.sig_index]
        elif key == 0 and self.state == EDIT:
            self.slots[self.edit_cursor] = (self.slots[self.edit_cursor] + 1) % 3

        if self.state != EDIT:
            self.edit_cursor = 0

    def tick(self) -> None:
        if self.state == RUNNING:
            self.beat_count = (self.beat_count + 1) % ACTIVE_BEATS[self.sig_index]


def snapshot(dut) -> dict[str, int]:
    return {
        "state": int(dut.state.value),
        "bpm_index": int(dut.bpm_index.value),
        "sig_index": int(dut.sig_index.value),
        "beat_count": int(dut.beat_count.value),
        "edit_cursor": int(dut.edit_cursor.value),
        "pattern": int(dut.pattern.value),
    }


def check_model(dut, model: RhythmModel, context: str = "") -> None:
    expected = {
        "state": model.state,
        "bpm_index": model.bpm_index,
        "sig_index": model.sig_index,
        "beat_count": model.beat_count,
        "edit_cursor": model.edit_cursor,
        "pattern": model.pattern,
    }
    actual = snapshot(dut)
    assert actual == expected, f"{context}: expected={expected}, actual={actual}"
