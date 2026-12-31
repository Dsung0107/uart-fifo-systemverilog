module uart_tx_tb;
    logic clk = 0;
    logic rst_n, start, tx, busy;
    logic [7:0] data;

    always #5 clk = ~clk;

    uart_tx #(.CLK_HZ(1600000), .BAUD(100000)) dut (
        .clk(clk), .rst_n(rst_n), .start(start),
        .data(data), .tx(tx), .busy(busy)
    );
    
    task send_and_check(input logic [7:0] b);
        data = b;
        start = 1;
        @(negedge clk);
        start = 0;
        data = ~b;

        @(negedge tx);
        repeat (8) @(negedge clk);
        if (tx !== 1'b0) $error("tx should be low for start bit");

        for (int i = 0; i < 8; i++) begin
            repeat (16) @(negedge clk);
            if (tx !== b[i]) $error("tx should be %0b for bit %0d", b[i], i);
        end

        repeat (16) @(negedge clk);
        if (tx !== 1'b1) $error("tx should be high for stop bit");
        

        wait (!busy);
        @(negedge clk);
    endtask

    initial begin
        rst_n = 0; start = 0; data = 0;
        @(negedge clk);
        @(negedge clk);
        rst_n = 1;

        if (tx !== 1'b1) $error("tx should be high after reset");
        if (busy !== 1'b0) $error("busy should be low after reset");

        send_and_check(8'h00);
        send_and_check(8'hFF);
        send_and_check(8'hA5);

        repeat (200) begin
            send_and_check($urandom_range(0, 255));
        end

        $display("done");
        $finish;
        
    end
    initial begin
        #1000000 $fatal(1, "timeout");
    end







endmodule