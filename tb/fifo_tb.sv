module fifo_tb;
  logic 	clk = 0;
  logic 	rst_n, wr_en, rd_en, full, empty;
  logic [7:0] 	wr_data, rd_data;

  logic [7:0] 	q[$];
  logic do_wr, do_rd;
  int reads = 0;

  always #5 clk = ~clk;

  fifo #(.WIDTH(8), .DEPTH(16)) dut (
    .clk(clk),		.rst_n(rst_n),
    .wr_en(wr_en),	.wr_data(wr_data),
    .rd_en(rd_en),	.rd_data(rd_data),
    .full(full),	.empty(empty)
  );

  initial begin
    rst_n = 0;  wr_en = 0;  rd_en = 0;  wr_data = 0;
    @(negedge clk);
    @(negedge clk);
    rst_n = 1;

    if (empty !== 1) $error("empty should be 1 after reset");
    if (full  !== 0) $error("full should be 0 after reset");
    
    wr_en = 1; wr_data = 8'hA5;
    @(negedge clk);
    wr_en = 0;

    if (empty !== 0) $error("empty should be 0 after write");
    if (rd_data !== 8'hA5) $error("wrong data: %0h", rd_data);
    rd_en = 1;
    @(negedge clk);
    rd_en = 0;
    if (empty !== 1) $error("empty should be 1 after popping A5");
    
    for (int i = 0; i < 16; i++) begin
      wr_en = 1;  wr_data = i;
      @(negedge clk);
      wr_en = 0;
    end
    
    if (full !== 1) $error("full should be 1 after 16 fills");
    wr_en = 1; wr_data = 8'hFF;
    @(negedge clk);
    wr_en = 0;
    if (full !== 1) $error("full should stay full even after a write");
    
    for (int i = 0; i < 16; i++) begin
       if (rd_data !== i) $error("wrong data: %0h", rd_data);
       rd_en = 1;
       @(negedge clk);
       rd_en = 0;
    end
    if (empty !== 1) $error("empty should be 1 after 16 pops");

    repeat (10000) begin
      wr_en = $urandom_range(0,1);
      rd_en = $urandom_range(0,1);
      wr_data = $urandom_range(0,255);

      do_wr = wr_en && (q.size() < 16);
      do_rd = rd_en && (q.size() > 0);

      if (do_rd) begin
        if (rd_data !== q[0]) $error("wrong data: %0h", rd_data);
        void'(q.pop_front());
        reads++;
      end
      if (do_wr) begin
        q.push_back(wr_data);
      end

      @(negedge clk);

      if (empty !== (q.size() == 0)) $error("empty is wrong");
      if (full  !== (q.size() == 16)) $error("full is wrong");

    end

    wr_en = 0; rd_en = 0;

    $display("random reads checked: %0d", reads);
    $finish;
  end

endmodule