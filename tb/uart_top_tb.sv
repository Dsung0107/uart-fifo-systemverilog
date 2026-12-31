module uart_top_tb;
    logic clk = 0;
    logic rst_n, wr_en, tx_full;
    logic [7:0] wr_data, rd_data;
    logic rx_empty, frame_err;

    always #5 clk = ~clk;

    logic pause = 0;
    logic serial;
    logic rd_en = 0;
    logic [7:0] q[$];
    int received = 0;

    uart_top #(.CLK_HZ(1600000), .BAUD(100000), .DEPTH(16)) dut (
        .clk(clk), .rst_n(rst_n),
        .wr_en(wr_en), .wr_data(wr_data),
        .tx(serial), .tx_full(tx_full),
        .rd_en(rd_en), .rx(serial),
        .rd_data(rd_data), .rx_empty(rx_empty),
        .frame_err(frame_err)
    );

    task write_byte(input logic [7:0] b);
        while (tx_full) @(negedge clk);
        
        wr_en <= 1'b1;
        q.push_back(b);
        wr_data <= b;
        @(negedge clk);
        wr_en <= 1'b0;
    endtask

    always @(negedge clk) begin
        rd_en = 0;
        if (!rx_empty && !pause) begin
            if (q.size() == 0) $error("got a byte nobody sent");
            else begin
                if (rd_data !== q.pop_front()) $error("got wrong byte: %0h", rd_data);
                received++;
            end
            rd_en = 1;
        end
        if (frame_err) $error("unexpected frame_err");
    end

    initial begin
        rst_n = 0; wr_en = 0; wr_data = 0;
        @(negedge clk);
        @(negedge clk);
        rst_n = 1;
        @(negedge clk);

        repeat (1000) begin
            write_byte($urandom_range(0, 255));
        end
        wait (received == 1000);
        pause = 1;
        repeat (16) begin
            write_byte($urandom_range(0, 255));
        end
        repeat (3000) @(negedge clk);
        if (received !== 1000) $error("not all bytes received: %0d left", 1000 - received);
        pause = 0;
        wait (received == 1016);
        repeat(200) @(negedge clk);
        if (received !== 1016) $error("not all bytes received: %0d left", 1016 - received);

        $display("done, received %0d bytes", received);
        $finish;

    end
    initial begin
        #5000000 $fatal(1, "timeout");
    end
endmodule