module uart_tx #(
    parameter int CLK_HZ = 50000000, parameter int BAUD = 115200
)(
    input logic clk, rst_n, start,
    input logic [7:0] data,
    output logic tx, busy
);
    localparam CLKS_PER_BIT = CLK_HZ / BAUD;
    typedef enum logic [1:0] {IDLE, START, DATA, STOP} state_t;
    state_t state;
    logic [$clog2(CLKS_PER_BIT)-1:0] clk_cnt; 
    logic [$clog2(8)-1:0] bit_idx;
    logic [7:0] shift;

    assign busy = (state != IDLE);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE; tx <= 1'b1;
            clk_cnt <= '0; bit_idx <= '0; shift <= '0;
        end else begin
            case (state)
                IDLE: begin
                    tx <= 1'b1;
                    clk_cnt <= '0;
                    bit_idx <= '0;
                    if (start) begin
                        shift <= data;
                        state <= START;
                    end
                end
                START: begin
                    tx <= 1'b0;
                    if (clk_cnt == CLKS_PER_BIT-1) begin
                        clk_cnt <= '0;
                        state <= DATA;
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end
                DATA: begin
                    tx <= shift[0];
                    if (clk_cnt == CLKS_PER_BIT-1) begin
                        clk_cnt <= '0;
                        shift <= shift >> 1;
                        if (bit_idx == 7)
                            state <= STOP;
                        else
                            bit_idx <= bit_idx + 1'b1;
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end
                STOP: begin
                    tx <= 1'b1;
                    if (clk_cnt == CLKS_PER_BIT-1) begin
                        clk_cnt <= '0;
                        state <= IDLE;
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end
            endcase
        end
    end










    assert property (@(posedge clk) disable iff(!rst_n) !busy |=> tx == 1'b1)
        else $error("tx should be high when not busy");

    
endmodule