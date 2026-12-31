module uart_rx #(
    parameter int CLK_HZ = 50000000, parameter int BAUD = 115200
)(
    input logic clk, rst_n, rx,
    output logic [7:0] data,
    output logic valid, frame_err
);
    localparam CLKS_PER_BIT = CLK_HZ / BAUD;
    logic rx_meta;
    logic rx_sync;
    typedef enum logic [2:0] {IDLE, START, DATA, STOP, RECOVER} state_t;
    state_t state;
    logic [$clog2(CLKS_PER_BIT)-1:0] clk_cnt;
    logic [$clog2(8)-1:0] bit_idx;
    logic [7:0] shift;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_meta <= 1'b1;
            rx_sync <= 1'b1;
        end else begin
            rx_meta <= rx;
            rx_sync <= rx_meta;
        end
    end
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE; clk_cnt <= '0; bit_idx <= '0; shift <= '0;
            data <= '0; valid <= 1'b0; frame_err <= 1'b0;
        end else begin
            valid <= 1'b0;
            frame_err <= 1'b0;
            case (state)
                IDLE: begin
                    clk_cnt <= '0; bit_idx <= '0; shift <= '0;
                    if (rx_sync == 1'b0) begin
                        state <= START;
                    end
                end
                START: begin
                    if (clk_cnt == CLKS_PER_BIT/2-1) begin
                        clk_cnt <= '0;
                        if (rx_sync == 1'b0) state <= DATA;
                        else state <= IDLE;
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end
                DATA: begin
                    if (clk_cnt == CLKS_PER_BIT-1) begin
                        clk_cnt <= '0;
                        shift <= {rx_sync, shift[7:1]};
                        if (bit_idx == 7)
                            state <= STOP;
                        else
                            bit_idx <= bit_idx + 1'b1;
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end
                STOP: begin
                    if (clk_cnt == CLKS_PER_BIT-1) begin
                        if (rx_sync == 1'b1) begin
                            data <= shift;
                            valid <= 1'b1;
                            state <= IDLE;
                        end else begin
                            frame_err <= 1'b1;
                            state <= RECOVER;
                        end
                        clk_cnt <= '0;
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end
                RECOVER: begin
                    if (rx_sync == 1'b1) begin
                        clk_cnt <= '0;
                        state <= IDLE;
                    end else
                        state <= RECOVER;
                end

            endcase
        end
    end


    assert property (@(posedge clk) disable iff(!rst_n) valid |=> !valid)
        else $error("valid should be high for only one cycle");

endmodule