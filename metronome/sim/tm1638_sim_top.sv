`timescale 1ns/1ps
module tm1638_sim_top;
    parameter integer SERIAL_DIV = 2;
    logic clk = 1'b0;
    logic reset;
    logic [7:0] display0, display1, display2, display3;
    logic [7:0] display4, display5, display6, display7;
    logic [7:0] leds;
    logic [7:0] keys;
    logic keys_valid;
    logic tm_strobe;
    logic tm_clock;
    logic dio_i;
    logic dio_o;
    logic dio_oe;

    always #1 clk = ~clk;

    tm1638_controller #(.SERIAL_DIV(SERIAL_DIV)) dut (
        .clk(clk), .reset(reset),
        .display0(display0), .display1(display1),
        .display2(display2), .display3(display3),
        .display4(display4), .display5(display5),
        .display6(display6), .display7(display7),
        .leds(leds), .keys(keys), .keys_valid(keys_valid),
        .tm_strobe(tm_strobe), .tm_clock(tm_clock),
        .dio_i(dio_i), .dio_o(dio_o), .dio_oe(dio_oe)
    );
endmodule
