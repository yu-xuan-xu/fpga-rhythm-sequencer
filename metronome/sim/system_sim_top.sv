`timescale 1ns/1ps
module system_sim_top;
    logic clk = 1'b0;
    logic reset;
    logic [7:0] display0, display1, display2, display3;
    logic [7:0] display4, display5, display6, display7;
    logic [7:0] keys;
    logic keys_valid;
    logic tm_strobe, tm_clock, dio_i, dio_o, dio_oe;
    logic [1:0] state;
    logic [2:0] bpm_index, sig_index, beat_count, edit_cursor;
    logic [7:0] pattern, button_pressed;
    logic beat_en;

    always #1 clk = ~clk;

    tm1638_controller #(.SERIAL_DIV(2)) tm1638 (
        .clk(clk), .reset(reset),
        .display0(display0), .display1(display1),
        .display2(display2), .display3(display3),
        .display4(display4), .display5(display5),
        .display6(display6), .display7(display7),
        .leds(8'h00), .keys(keys), .keys_valid(keys_valid),
        .tm_strobe(tm_strobe), .tm_clock(tm_clock),
        .dio_i(dio_i), .dio_o(dio_o), .dio_oe(dio_oe)
    );

    rhythm_core #(.CLK_HZ(600), .DEBOUNCE_SCANS(3)) core (
        .clk(clk), .reset(reset), .raw_keys(keys), .keys_valid(keys_valid),
        .display0(display0), .display1(display1),
        .display2(display2), .display3(display3),
        .display4(display4), .display5(display5),
        .display6(display6), .display7(display7),
        .state(state), .bpm_index(bpm_index), .sig_index(sig_index),
        .beat_count(beat_count), .edit_cursor(edit_cursor), .pattern(pattern),
        .beat_en(beat_en), .button_pressed(button_pressed)
    );
endmodule
