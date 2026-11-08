module top (
    // TM1638 pins (connect to ledandkey instance)
    output logic tm_clock,
    output logic tm_strobe,
    inout logic tm_dio
);
    // internal 6 MHz oscillator (48 MHz / 8)
    logic clk;
    SB_HFOSC #(.CLKHF_DIV("0b11")) inthosc (
        .CLKHFPU(1'b1),
        .CLKHFEN(1'b1),
        .CLKHF(clk)
    );

    // power-on reset: por_cnt starts at 0 on iCE40; reset is HIGH
    // while por_cnt[3]==0 (first 8 cycles), then deasserts
    logic [3:0] por_cnt = 4'h0;
    logic reset;

    assign reset = !por_cnt[3];

    always_ff @(posedge clk)
        por_cnt <= (por_cnt == 4'hF) ? 4'hF : por_cnt + 4'd1;

    // ledandkey wiring
    logic [7:0] display_arr [7:0];
    logic [7:0] keys;
    logic keys_valid;

    logic tm_clock_w, tm_strobe_w;

    ledandkey lk (
        .clock (clk),
        .reset (reset),
        .display0(display_arr[0]),
        .display1(display_arr[1]),
        .display2(display_arr[2]),
        .display3(display_arr[3]),
        .display4(display_arr[4]),
        .display5(display_arr[5]),
        .display6(display_arr[6]),
        .display7(display_arr[7]),
        .leds (8'h00),
        .keys (keys),
        .keys_valid(keys_valid),
        .tm_strobe (tm_strobe_w),
        .tm_clock (tm_clock_w),
        .tm_dio (tm_dio)
    );

    // map top-level TM1638 output ports from ledandkey
    assign tm_clock = tm_clock_w;
    assign tm_strobe = tm_strobe_w;

    logic [1:0] state;
    logic beat_en;
    logic [2:0] bpm_index;
    logic [2:0] sig_index;
    logic [2:0] beat_count;
    logic [2:0] edit_cursor;
    logic [7:0] pattern;
    logic [7:0] button_pressed;

    rhythm_core core (
        .clk(clk),
        .reset(reset),
        .raw_keys(keys),
        .keys_valid(keys_valid),
        .display7 (display_arr[7]),
        .display6 (display_arr[6]),
        .display5 (display_arr[5]),
        .display4 (display_arr[4]),
        .display3 (display_arr[3]),
        .display2 (display_arr[2]),
        .display1 (display_arr[1]),
        .display0 (display_arr[0]),
        .state(state),
        .bpm_index(bpm_index),
        .sig_index(sig_index),
        .beat_count(beat_count),
        .edit_cursor(edit_cursor),
        .pattern(pattern),
        .beat_en(beat_en),
        .button_pressed(button_pressed)
    );

endmodule
