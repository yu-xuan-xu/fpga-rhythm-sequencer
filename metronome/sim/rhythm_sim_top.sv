`timescale 1ns/1ps
module rhythm_sim_top;
    parameter integer CLK_HZ = 600;
    parameter integer DEBOUNCE_SCANS = 1;

    logic clk = 1'b0;
    logic reset;
    logic [7:0] raw_keys;
    logic keys_valid;
    logic [7:0] display0, display1, display2, display3;
    logic [7:0] display4, display5, display6, display7;
    logic [1:0] state;
    logic [2:0] bpm_index, sig_index, beat_count, edit_cursor;
    logic [7:0] pattern;
    logic beat_en;
    logic [7:0] button_pressed;

    always #1 clk = ~clk;

    rhythm_core #(
        .CLK_HZ(CLK_HZ),
        .DEBOUNCE_SCANS(DEBOUNCE_SCANS)
    ) dut (
        .clk(clk), .reset(reset),
        .raw_keys(raw_keys), .keys_valid(keys_valid),
        .display0(display0), .display1(display1),
        .display2(display2), .display3(display3),
        .display4(display4), .display5(display5),
        .display6(display6), .display7(display7),
        .state(state), .bpm_index(bpm_index), .sig_index(sig_index),
        .beat_count(beat_count), .edit_cursor(edit_cursor),
        .pattern(pattern), .beat_en(beat_en),
        .button_pressed(button_pressed)
    );
endmodule
