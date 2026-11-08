module rhythm_core #(
    parameter integer CLK_HZ = 6_000_000,
    parameter integer DEBOUNCE_SCANS = 3
) (
    input  logic       clk,
    input  logic       reset,
    input  logic [7:0] raw_keys,
    input  logic       keys_valid,
    output logic [7:0] display0,
    output logic [7:0] display1,
    output logic [7:0] display2,
    output logic [7:0] display3,
    output logic [7:0] display4,
    output logic [7:0] display5,
    output logic [7:0] display6,
    output logic [7:0] display7,
    output logic [1:0] state,
    output logic [2:0] bpm_index,
    output logic [2:0] sig_index,
    output logic [2:0] beat_count,
    output logic [2:0] edit_cursor,
    output logic [7:0] pattern,
    output logic       beat_en,
    output logic [7:0] button_pressed
);
    logic [7:0] debounced_keys;
    logic enter_running;
    logic enter_idle;
    logic enter_edit;
    logic [2:0] next_sig_index;

    button_conditioner #(.STABLE_SCANS(DEBOUNCE_SCANS)) buttons (
        .clk(clk),
        .reset(reset),
        .scan_valid(keys_valid),
        .raw_keys(raw_keys),
        .debounced_keys(debounced_keys),
        .pressed(button_pressed)
    );

    always_comb begin
        next_sig_index = sig_index;
        if (button_pressed[5] ^ button_pressed[4]) begin
            if (button_pressed[5] && sig_index < 3'd2)
                next_sig_index = sig_index + 3'd1;
            else if (button_pressed[4] && sig_index > 3'd0)
                next_sig_index = sig_index - 3'd1;
        end
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            bpm_index <= 3'd2;
            sig_index <= 3'd2;
        end else begin
            sig_index <= next_sig_index;
            if (button_pressed[7] ^ button_pressed[6]) begin
                if (button_pressed[7] && bpm_index < 3'd5)
                    bpm_index <= bpm_index + 3'd1;
                else if (button_pressed[6] && bpm_index > 3'd0)
                    bpm_index <= bpm_index - 3'd1;
            end
        end
    end

    sequencer_fsm fsm (
        .clk(clk),
        .reset(reset),
        .start_btn(button_pressed[3]),
        .edit_btn(button_pressed[2]),
        .state(state),
        .enter_running(enter_running),
        .enter_idle(enter_idle),
        .enter_edit(enter_edit)
    );

    bpm_divider #(.CLK_HZ(CLK_HZ)) tempo (
        .clk(clk),
        .reset(reset),
        .run_enable(state == 2'b01),
        .restart(enter_running),
        .bpm_index(bpm_index),
        .beat_en(beat_en)
    );

    beat_counter counter (
        .clk(clk),
        .reset(reset),
        .beat_en(beat_en),
        .sig_index(next_sig_index),
        .state(state),
        .beat_count(beat_count)
    );

    pattern_reg pattern_store (
        .clk(clk),
        .reset(reset),
        .state(state),
        .next_btn(button_pressed[1]),
        .cycle_btn(button_pressed[0]),
        .sig_index(next_sig_index),
        .edit_cursor(edit_cursor),
        .pattern(pattern)
    );

    display_ctrl display (
        .clk(clk),
        .reset(reset),
        .state(state),
        .bpm_index(bpm_index),
        .sig_index(sig_index),
        .beat_count(beat_count),
        .edit_cursor(edit_cursor),
        .pattern(pattern),
        .display7(display7),
        .display6(display6),
        .display5(display5),
        .display4(display4),
        .display3(display3),
        .display2(display2),
        .display1(display1),
        .display0(display0)
    );

`ifndef SYNTHESIS
    logic previous_beat_en;
    always_ff @(posedge clk) begin
        if (reset) begin
            previous_beat_en <= 1'b0;
        end else begin
            assert (state != 2'b11) else $fatal(1, "illegal sequencer state");
            assert (beat_count < ((sig_index == 0) ? 2 :
                                 (sig_index == 1) ? 3 : 4))
                else $fatal(1, "beat_count outside active signature");
            assert (!(beat_en && previous_beat_en))
                else $fatal(1, "beat_en wider than one clock");
            previous_beat_en <= beat_en;
        end
    end
`endif
endmodule
