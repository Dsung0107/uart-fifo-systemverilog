module uart_top #(
    parameter int CLK_HZ = 50000000, parameter int BAUD = 115200 ,
    parameter int DEPTH = 16

)(
    input logic clk, rst_n, 

    input logic wr_en, 
    input logic [7:0] wr_data, 
    output logic tx, tx_full,

    input logic rd_en, rx, 
    output logic [7:0] rd_data, 
    output logic rx_empty, frame_err
);
    logic [7:0] tx_fifo_data, rx_data;
    logic tx_empty, tx_busy, tx_start, rx_valid, rx_full;

    fifo #(.WIDTH(8), .DEPTH(DEPTH)) tx_fifo (
        .clk(clk), .rst_n(rst_n),
        .wr_en(wr_en), .wr_data(wr_data),
        .rd_en(tx_start), .rd_data(tx_fifo_data),
        .full(tx_full), .empty(tx_empty)
    );

    fifo #(.WIDTH(8), .DEPTH(DEPTH)) rx_fifo (
        .clk(clk), .rst_n(rst_n),
        .wr_en(rx_valid), .wr_data(rx_data),
        .rd_en(rd_en), .rd_data(rd_data),
        .full(rx_full), .empty(rx_empty)
    );

    uart_tx #(.CLK_HZ(CLK_HZ), .BAUD(BAUD)) u_tx (
        .clk(clk), .rst_n(rst_n),
        .start(tx_start), .data(tx_fifo_data),
        .tx(tx), .busy(tx_busy)
    );

    uart_rx #(.CLK_HZ(CLK_HZ), .BAUD(BAUD)) u_rx (
        .clk(clk), .rst_n(rst_n),
        .rx(rx), .data(rx_data),
        .valid(rx_valid), .frame_err(frame_err)
    );


    assign tx_start = !tx_empty && !tx_busy;
endmodule