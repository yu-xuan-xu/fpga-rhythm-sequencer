module sequencer_fsm (
    input  logic clk,
    input  logic reset,
    input  logic start_btn, // rising edge
    input  logic edit_btn, // rising edge
    output logic [1:0] state, // 00=IDLE, 01=RUNNING, 10=EDIT
    output logic enter_running,
    output logic enter_idle,
    output logic enter_edit
);
    typedef enum logic [1:0] {
        IDLE = 2'b00,
        RUNNING = 2'b01,
        EDIT = 2'b10
    } state_t;

    state_t current_state;
    assign state = current_state;

    always_ff @(posedge clk) begin
        if (reset) begin
            current_state <= IDLE; // start from IDLE
            enter_running <= 1'b0;
            enter_idle <= 1'b0;
            enter_edit <= 1'b0;
        end else begin
            enter_running <= 1'b0;
            enter_idle <= 1'b0;
            enter_edit <= 1'b0;
            case (current_state)
                IDLE: if (start_btn) begin
                    current_state <= RUNNING;
                    enter_running <= 1'b1;
                end
                RUNNING: if (start_btn) begin
                    current_state <= IDLE;
                    enter_idle <= 1'b1;
                end else if (edit_btn) begin
                    current_state <= EDIT;
                    enter_edit <= 1'b1;
                end
                EDIT: if (edit_btn) begin
                    current_state <= RUNNING;
                    enter_running <= 1'b1;
                end
                default: current_state <= IDLE; // default to IDLE
            endcase
        end
    end
endmodule
