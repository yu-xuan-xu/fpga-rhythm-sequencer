module tm1638_controller #(
    parameter integer SERIAL_DIV = 16,
    parameter integer BRIGHTNESS = 5
) (
    input  logic       clk,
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
    input  logic       dio_i,
    output logic       dio_o,
    output logic       dio_oe
);
    localparam integer DIV_W = (SERIAL_DIV <= 1) ? 1 : $clog2(SERIAL_DIV);

    logic [DIV_W-1:0] serial_count;
    logic serial_enable;
    logic byte_start;
    logic byte_write;
    logic [7:0] byte_tx;
    logic [7:0] byte_rx;
    logic byte_busy;
    logic byte_done;
    logic [3:0] bit_index;
    logic [7:0] shift_tx;
    logic [7:0] shift_rx;

    typedef enum logic [3:0] {
        INIT_DISPLAY_START,
        INIT_DISPLAY_WAIT,
        INIT_MODE_START,
        INIT_MODE_WAIT,
        WRITE_ADDR_START,
        WRITE_ADDR_WAIT,
        WRITE_DATA_START,
        WRITE_DATA_WAIT,
        READ_CMD_START,
        READ_CMD_WAIT,
        READ_DATA_START,
        READ_DATA_WAIT
    } controller_state_t;

    controller_state_t state;
    logic [4:0] data_index;
    logic [2:0] read_index;

    function automatic logic [7:0] frame_byte(input logic [4:0] index);
        begin
            case (index)
                5'd0:  frame_byte = display7;
                5'd1:  frame_byte = {7'b0, leds[7]};
                5'd2:  frame_byte = display6;
                5'd3:  frame_byte = {7'b0, leds[6]};
                5'd4:  frame_byte = display5;
                5'd5:  frame_byte = {7'b0, leds[5]};
                5'd6:  frame_byte = display4;
                5'd7:  frame_byte = {7'b0, leds[4]};
                5'd8:  frame_byte = display3;
                5'd9:  frame_byte = {7'b0, leds[3]};
                5'd10: frame_byte = display2;
                5'd11: frame_byte = {7'b0, leds[2]};
                5'd12: frame_byte = display1;
                5'd13: frame_byte = {7'b0, leds[1]};
                5'd14: frame_byte = display0;
                default: frame_byte = {7'b0, leds[0]};
            endcase
        end
    endfunction

    always_ff @(posedge clk) begin
        if (reset) begin
            serial_count <= SERIAL_DIV - 1;
            serial_enable <= 1'b0;
        end else if (serial_count == 0) begin
            serial_count <= SERIAL_DIV - 1;
            serial_enable <= 1'b1;
        end else begin
            serial_count <= serial_count - 1'b1;
            serial_enable <= 1'b0;
        end
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            tm_clock <= 1'b0;
            dio_o <= 1'b0;
            byte_rx <= 8'h00;
            byte_busy <= 1'b0;
            byte_done <= 1'b0;
            bit_index <= 4'd0;
            shift_tx <= 8'h00;
            shift_rx <= 8'h00;
        end else begin
            byte_done <= 1'b0;
            if (byte_start && !byte_busy) begin
                byte_busy <= 1'b1;
                bit_index <= 4'd0;
                shift_tx <= byte_tx;
                shift_rx <= 8'h00;
                dio_o <= byte_tx[0];
                tm_clock <= 1'b0;
            end else if (byte_busy && serial_enable) begin
                if (!tm_clock) begin
                    tm_clock <= 1'b1;
                    if (!byte_write)
                        shift_rx[bit_index] <= dio_i;
                end else begin
                    tm_clock <= 1'b0;
                    if (bit_index == 4'd7) begin
                        byte_busy <= 1'b0;
                        byte_done <= 1'b1;
                        byte_rx <= shift_rx;
                    end else begin
                        bit_index <= bit_index + 1'b1;
                        dio_o <= shift_tx[bit_index + 1'b1];
                    end
                end
            end
        end
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= INIT_DISPLAY_START;
            tm_strobe <= 1'b1;
            dio_oe <= 1'b1;
            byte_start <= 1'b0;
            byte_write <= 1'b1;
            byte_tx <= 8'h00;
            data_index <= 5'd0;
            read_index <= 3'd0;
            keys <= 8'h00;
            keys_valid <= 1'b0;
        end else begin
            byte_start <= 1'b0;
            keys_valid <= 1'b0;
            case (state)
                INIT_DISPLAY_START: begin
                    tm_strobe <= 1'b0;
                    dio_oe <= 1'b1;
                    byte_write <= 1'b1;
                    byte_tx <= 8'h88 | BRIGHTNESS[2:0];
                    byte_start <= 1'b1;
                    state <= INIT_DISPLAY_WAIT;
                end
                INIT_DISPLAY_WAIT: if (byte_done) begin
                    tm_strobe <= 1'b1;
                    state <= INIT_MODE_START;
                end
                INIT_MODE_START: begin
                    tm_strobe <= 1'b0;
                    byte_tx <= 8'h40;
                    byte_start <= 1'b1;
                    state <= INIT_MODE_WAIT;
                end
                INIT_MODE_WAIT: if (byte_done) begin
                    tm_strobe <= 1'b1;
                    state <= WRITE_ADDR_START;
                end
                WRITE_ADDR_START: begin
                    tm_strobe <= 1'b0;
                    dio_oe <= 1'b1;
                    byte_write <= 1'b1;
                    byte_tx <= 8'hC0;
                    byte_start <= 1'b1;
                    data_index <= 5'd0;
                    state <= WRITE_ADDR_WAIT;
                end
                WRITE_ADDR_WAIT: if (byte_done)
                    state <= WRITE_DATA_START;
                WRITE_DATA_START: begin
                    byte_tx <= frame_byte(data_index);
                    byte_start <= 1'b1;
                    state <= WRITE_DATA_WAIT;
                end
                WRITE_DATA_WAIT: if (byte_done) begin
                    if (data_index == 5'd15) begin
                        tm_strobe <= 1'b1;
                        state <= READ_CMD_START;
                    end else begin
                        data_index <= data_index + 1'b1;
                        state <= WRITE_DATA_START;
                    end
                end
                READ_CMD_START: begin
                    tm_strobe <= 1'b0;
                    dio_oe <= 1'b1;
                    byte_write <= 1'b1;
                    byte_tx <= 8'h42;
                    byte_start <= 1'b1;
                    read_index <= 3'd0;
                    state <= READ_CMD_WAIT;
                end
                READ_CMD_WAIT: if (byte_done) begin
                    dio_oe <= 1'b0;
                    state <= READ_DATA_START;
                end
                READ_DATA_START: begin
                    byte_write <= 1'b0;
                    byte_tx <= 8'h00;
                    byte_start <= 1'b1;
                    state <= READ_DATA_WAIT;
                end
                READ_DATA_WAIT: if (byte_done) begin
                    case (read_index)
                        3'd0: begin keys[7] <= byte_rx[0]; keys[3] <= byte_rx[4]; end
                        3'd1: begin keys[6] <= byte_rx[0]; keys[2] <= byte_rx[4]; end
                        3'd2: begin keys[5] <= byte_rx[0]; keys[1] <= byte_rx[4]; end
                        default: begin keys[4] <= byte_rx[0]; keys[0] <= byte_rx[4]; end
                    endcase
                    if (read_index == 3'd3) begin
                        tm_strobe <= 1'b1;
                        dio_oe <= 1'b1;
                        keys_valid <= 1'b1;
                        state <= WRITE_ADDR_START;
                    end else begin
                        read_index <= read_index + 1'b1;
                        state <= READ_DATA_START;
                    end
                end
                default: state <= INIT_DISPLAY_START;
            endcase
        end
    end

`ifndef SYNTHESIS
    always_ff @(posedge clk) begin
        if (!reset) begin
            assert (!(tm_strobe && tm_clock))
                else $fatal(1, "TM1638 clock active while strobe is high");
            assert (!(byte_start && byte_busy))
                else $fatal(1, "TM1638 byte start while engine busy");
        end
    end
`endif
endmodule
