module uart_rx_tb;
    logic clk = 0;
    logic rst_n, rx, valid, frame_err;
    logic [7:0] data;

    always #5 clk = ~clk;

    uart_rx #(.CLK_HZ(1600000), .BAUD(100000)) dut (
        .clk(clk), .rst_n(rst_n), .rx(rx),
        .data(data), .valid(valid), .frame_err(frame_err)
    );

    logic [7:0] q[$];
    int received = 0;
    int frame_errs = 0;
    task send_byte(input logic [7:0] b);
        q.push_back(b);
        rx <= 1'b0;
        repeat (16) @(negedge clk);
        for (int i = 0; i < 8; i++) begin
            rx <= b[i];
            repeat (16) @(negedge clk);
        end
        rx <= 1'b1;
        repeat (16) @(negedge clk);
    endtask
    task send_bad_byte(input logic [7:0] b, input int low_bits);
        rx <= 1'b0;
        repeat (16) @(negedge clk);
        for (int i = 0; i < 8; i++) begin
            rx <= b[i];
            repeat (16) @(negedge clk);
        end
        rx <= 1'b0;
        repeat (16 * low_bits) @(negedge clk);
        rx <= 1'b1;
        repeat (200) @(negedge clk);
    endtask

    always @(negedge clk) begin
        if (valid) begin
            if (q.size() == 0) $error("got a byte nobody sent");
            else begin
                if (data !== q.pop_front()) $error("got wrong byte: %0h", data);
                received++;
            end
        end
        if (frame_err) frame_errs++;
    end

    initial begin
        rst_n = 0; rx = 1'b1;
        @(negedge clk);
        @(negedge clk);
        rst_n = 1;
        @(negedge clk);

        send_byte(8'h00);
        send_byte(8'hFF);
        send_byte(8'hA5);

        repeat (200) begin
            send_byte($urandom_range(0, 255));
        end

        repeat (32) @(negedge clk);
        if (q.size() !== 0) $error("not all bytes received: %0d left", q.size());
        if (frame_errs !== 0) $error("no frame errors expected, got %0d", frame_errs);
        send_bad_byte(8'h55, 1);
        if (frame_errs !== 1) $error("expected 1 frame error, got %0d", frame_errs);
        if (received !== 203) $error("expected 203 bytes received, got %0d", received);
        send_byte(8'h3C); 
        if (frame_errs !== 1) $error("expected 1 frame error, got %0d", frame_errs);
        if (received !== 204) $error("expected 204 bytes received, got %0d", received);
        send_bad_byte(8'h55, 2);
        if (frame_errs !== 2) $error("expected 2 frame errors, got %0d", frame_errs);
        if (received !== 204) $error("expected 204 bytes received, got %0d", received);
        $display("done, received %0d bytes", received);
        $display("frame errors: %0d", frame_errs);
        $finish;

    end
    initial begin
        #1000000 $fatal(1, "timeout");
    end
endmodule