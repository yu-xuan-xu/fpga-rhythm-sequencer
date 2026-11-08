module bpm_divider #(
    parameter integer CLK_HZ = 6_000_000
) (
    input  logic clk,
    input  logic reset,
    input  logic run_enable,
    input  logic restart,
    input  logic [2:0] bpm_index,
    output logic beat_en
);

    logic [31:0] cycles_per_beat;
    logic [31:0] counter;

    always_comb begin
        case (bpm_index)
            3'd0: cycles_per_beat = CLK_HZ;
            3'd1: cycles_per_beat = (CLK_HZ * 3) / 4;
            3'd2: cycles_per_beat = (CLK_HZ * 3) / 5;
            3'd3: cycles_per_beat = CLK_HZ / 2;
            3'd4: cycles_per_beat = ((CLK_HZ * 3) + 3) / 7;
            3'd5: cycles_per_beat = ((CLK_HZ * 3) + 4) / 8;
            default: cycles_per_beat = CLK_HZ;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset || restart || !run_enable) begin
            counter <= cycles_per_beat - 1'b1;
            beat_en <= 1'b0;
        end else if (counter == 0) begin
            counter <= cycles_per_beat - 1'b1;
            beat_en <= 1'b1;
        end else begin
            counter <= counter - 1'b1;
            beat_en <= 1'b0;
        end
    end

endmodule
