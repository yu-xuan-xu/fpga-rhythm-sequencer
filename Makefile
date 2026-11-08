SHELL := /bin/bash
ROOT := $(abspath .)
PYTHON := $(ROOT)/.venv/bin/python
COCOTB_CONFIG := $(ROOT)/.venv/bin/cocotb-config
COCOTB_MAKEFILE := $(shell $(COCOTB_CONFIG) --makefiles)/Makefile.sim
SIM ?= icarus
SYSTEM_TEST_MODULE ?= test_system
SYSTEM_BUILD ?= $(ROOT)/sim_build/system

CORE_SOURCES := \
	$(ROOT)/metronome/sim/rhythm_sim_top.sv \
	$(ROOT)/metronome/rhythm_core.sv \
	$(ROOT)/metronome/button_conditioner.sv \
	$(ROOT)/metronome/sequencer_fsm.sv \
	$(ROOT)/metronome/bpm_divider.sv \
	$(ROOT)/metronome/beat_counter.sv \
	$(ROOT)/metronome/pattern_reg.sv \
	$(ROOT)/metronome/display_ctrl.sv \
	$(ROOT)/common/seven_segments_hex.sv

TM_SOURCES := \
	$(ROOT)/metronome/sim/tm1638_sim_top.sv \
	$(ROOT)/metronome/tm1638_controller.sv

SYSTEM_SOURCES := \
	$(ROOT)/metronome/sim/system_sim_top.sv \
	$(filter-out $(ROOT)/metronome/sim/rhythm_sim_top.sv,$(CORE_SOURCES)) \
	$(ROOT)/metronome/tm1638_controller.sv

.PHONY: test test-core test-protocol test-system demo regress lint synth timing clean

test: test-core test-protocol test-system

test-core:
	PYTHONPATH=$(ROOT)/tests PATH=$(ROOT)/.venv/bin:$$PATH \
	$(MAKE) -f $(COCOTB_MAKEFILE) SIM=$(SIM) TOPLEVEL_LANG=verilog \
	VERILOG_SOURCES="$(CORE_SOURCES)" TOPLEVEL=rhythm_sim_top \
	COCOTB_TEST_MODULES=test_core SIM_BUILD=$(ROOT)/sim_build/core

test-protocol:
	PYTHONPATH=$(ROOT)/tests PATH=$(ROOT)/.venv/bin:$$PATH \
	$(MAKE) -f $(COCOTB_MAKEFILE) SIM=$(SIM) TOPLEVEL_LANG=verilog \
	VERILOG_SOURCES="$(TM_SOURCES)" TOPLEVEL=tm1638_sim_top \
	COCOTB_TEST_MODULES=test_tm1638 SIM_BUILD=$(ROOT)/sim_build/tm1638

test-system:
	PYTHONPATH=$(ROOT)/tests PATH=$(ROOT)/.venv/bin:$$PATH \
	$(MAKE) -f $(COCOTB_MAKEFILE) SIM=$(SIM) TOPLEVEL_LANG=verilog \
	VERILOG_SOURCES="$(SYSTEM_SOURCES)" TOPLEVEL=system_sim_top \
	COCOTB_TEST_MODULES=$(SYSTEM_TEST_MODULE) SIM_BUILD=$(SYSTEM_BUILD)

demo:
	$(MAKE) test-system SYSTEM_TEST_MODULE=demo_rhythm SYSTEM_BUILD=$(ROOT)/sim_build/demo
	$(PYTHON) scripts/render_rhythm_demo.py

regress:
	$(PYTHON) scripts/regress.py

lint:
	iverilog -g2012 -s rhythm_core -o /tmp/rhythm_core.sim $(filter-out %/rhythm_sim_top.sv,$(CORE_SOURCES))
	yosys -q -p "read_verilog -sv -DSYNTHESIS metronome/top.sv metronome/rhythm_core.sv metronome/button_conditioner.sv metronome/sequencer_fsm.sv metronome/bpm_divider.sv metronome/beat_counter.sv metronome/pattern_reg.sv metronome/display_ctrl.sv metronome/tm1638_controller.sv metronome/ledandkey.sv common/seven_segments_hex.sv; hierarchy -top top; synth_ice40 -top top; check"

synth:
	mkdir -p results/build
	yosys -p "read_verilog -sv -DSYNTHESIS metronome/top.sv metronome/rhythm_core.sv metronome/button_conditioner.sv metronome/sequencer_fsm.sv metronome/bpm_divider.sv metronome/beat_counter.sv metronome/pattern_reg.sv metronome/display_ctrl.sv metronome/tm1638_controller.sv metronome/ledandkey.sv common/seven_segments_hex.sv; hierarchy -top top; synth_ice40 -top top -json results/build/top.json; tee -o results/build/synthesis.txt stat"

timing: synth
	nextpnr-ice40 --up5k --package sg48 --freq 6 --pcf metronome/pins.pcf --json results/build/top.json --asc results/build/top.asc --report results/build/timing.json 2>&1 | tee results/build/nextpnr.log
	icepack results/build/top.asc results/build/rhythm-v2.bin

clean:
	rm -rf sim_build results/build results/core_seed_*.json
