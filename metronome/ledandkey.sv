module ledandkey #(
    parameter integer CLICK_DIV_X2 = 16,
    parameter integer BRIGHTNESS = 5
) (
    input  logic       clock,
    input  logic       reset,
    input  logic [7:0] display0,
    input  logic [7:0] display1,
    input  logic [7:0] display2,
    input  logic [7:0] display3,
    input  logic [7:0] display4,
    input  logic [7:0] display5,
    input  logic [7:0] display6,
    input  logic [7:0] display7,
    input  logic [7:0] leds,
    output logic [7:0] keys,
    output logic       keys_valid,
    output logic       tm_strobe,
    output logic       tm_clock,
    inout  logic       tm_dio
);
    logic dio_i;
    logic dio_o;
    logic dio_oe;

    /* verilator lint_off PINMISSING */
    SB_IO #(
        .PIN_TYPE(6'b101001),
        .PULLUP(1'b1)
    ) tm_dio_io (
        .PACKAGE_PIN(tm_dio),
        .OUTPUT_ENABLE(dio_oe),
        .D_IN_0(dio_i),
        .D_OUT_0(dio_o)
    );
    /* verilator lint_on PINMISSING */

    tm1638_controller #(
        .SERIAL_DIV(CLICK_DIV_X2),
        .BRIGHTNESS(BRIGHTNESS)
    ) controller (
        .clk(clock),
        .reset(reset),
        .display0(display0), .display1(display1),
        .display2(display2), .display3(display3),
        .display4(display4), .display5(display5),
        .display6(display6), .display7(display7),
        .leds(leds),
        .keys(keys),
        .keys_valid(keys_valid),
        .tm_strobe(tm_strobe),
        .tm_clock(tm_clock),
        .dio_i(dio_i),
        .dio_o(dio_o),
        .dio_oe(dio_oe)
    );
endmodule
