module button_conditioner #(
    parameter integer STABLE_SCANS = 3
) (
    input  logic       clk,
    input  logic       reset,
    input  logic       scan_valid,
    input  logic [7:0] raw_keys,
    output logic [7:0] debounced_keys,
    output logic [7:0] pressed
);
    localparam integer COUNT_W = (STABLE_SCANS <= 1) ? 1 : $clog2(STABLE_SCANS);
    logic [COUNT_W-1:0] stable_count [7:0];
    integer i;

    always_ff @(posedge clk) begin
        if (reset) begin
            debounced_keys <= 8'h00;
            pressed <= 8'h00;
            for (i = 0; i < 8; i = i + 1)
                stable_count[i] <= '0;
        end else begin
            pressed <= 8'h00;
            if (scan_valid) begin
                for (i = 0; i < 8; i = i + 1) begin
                    if (raw_keys[i] == debounced_keys[i]) begin
                        stable_count[i] <= '0;
                    end else if ((STABLE_SCANS <= 1) ||
                                 (stable_count[i] >= STABLE_SCANS - 1)) begin
                        debounced_keys[i] <= raw_keys[i];
                        pressed[i] <= raw_keys[i];
                        stable_count[i] <= '0;
                    end else begin
                        stable_count[i] <= stable_count[i] + 1'b1;
                    end
                end
            end
        end
    end
endmodule
