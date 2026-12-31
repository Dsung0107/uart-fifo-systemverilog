module fifo #(
  parameter int WIDTH = 8,
  parameter int DEPTH = 16
)(
  input logic			clk,
  input logic			rst_n,
  input logic			wr_en,
  input logic	[WIDTH-1:0]	wr_data,
  input logic			rd_en,
  output logic	[WIDTH-1:0]	rd_data,
  output logic			full,
  output logic			empty
);
  localparam int AW = $clog2(DEPTH); // like a VHDL constant; AW = address width

  logic [WIDTH-1:0] mem [0:DEPTH-1];
  logic [AW:0] wr_ptr;
  logic [AW:0] rd_ptr;
  
  assign empty = (wr_ptr[AW] == rd_ptr[AW]) && (wr_ptr[AW-1:0] == rd_ptr[AW-1:0]);
  assign full = (wr_ptr[AW] != rd_ptr[AW]) && (wr_ptr[AW-1:0] == rd_ptr[AW-1:0]);


  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      wr_ptr <= '0;
    else if (wr_en == 1 && !full)
      wr_ptr <= wr_ptr + 1'b1;
  end

  always_ff @(posedge clk) begin
    if (wr_en == 1 && !full)
      mem[wr_ptr[AW-1:0]] <= wr_data;
    
  end
  
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      rd_ptr <= '0;
    else if (rd_en == 1 && !empty)
      rd_ptr <= rd_ptr + 1'b1;
  end

  assign rd_data = mem[rd_ptr[AW-1:0]];


  assert property (@(posedge clk) disable iff(!rst_n) !(full && empty))
    else $error("fifo full and empty at the same time");
  assert property (@(posedge clk) disable iff(!rst_n) (wr_en && full) |=> $stable(wr_ptr))
    else $error("fifo full but write pointer changed");
  assert property (@(posedge clk) disable iff(!rst_n) (rd_en && empty) |=> $stable(rd_ptr))
    else $error("fifo empty but read pointer changed");
  
endmodule