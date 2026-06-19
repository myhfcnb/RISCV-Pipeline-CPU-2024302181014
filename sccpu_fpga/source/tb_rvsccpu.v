`timescale 1ns / 1ps

module tb_rvsccpu;

  parameter IMEM_FILE = "Test_30_Instr.dat";
  parameter RUN_CYCLES = 2000;

  reg clk;
  reg reset;
  reg [15:0] sw_i;

  wire [31:0] instr;
  wire [31:0] pc;
  wire        memwrite;
  wire [31:0] cpu_data_out;
  wire [31:0] cpu_data_addr;
  wire [31:0] cpu_data_in;
  wire [31:0] dm_din;
  wire [31:0] dm_dout;
  wire [31:0] cpuseg7_data;
  wire [31:0] reg_data;
  wire [6:0]  ram_addr;
  wire        ram_we;
  wire        seg7_we;

  integer cycle_count;

  initial begin
    clk = 1'b0;
    reset = 1'b1;
    sw_i = 16'b0;
    cycle_count = 0;
    #40 reset = 1'b0;
  end

  always #5 clk = ~clk;

  always @(posedge clk) begin
    if (reset)
      cycle_count <= 0;
    else if (cycle_count < RUN_CYCLES)
      cycle_count <= cycle_count + 1;
    else
      $finish;
  end

  rvsccpu U_CPU(
      .clk(clk),
      .reset(reset),
      .inst_in(instr),
      .Data_in(cpu_data_in),
      .mem_w(memwrite),
      .PC_out(pc),
      .Addr_out(cpu_data_addr),
      .Data_out(cpu_data_out),
      .reg_sel(sw_i[4:0]),
      .reg_data(reg_data)
  );

  imem #(
      .MEMFILE(IMEM_FILE)
  ) U_IM(
      .a(pc[8:2]),
      .spo(instr)
  );

  dm U_DM(
      .clk(clk),
      .DMWr(ram_we),
      .addr({23'b0, ram_addr, 2'b00}),
      .din(dm_din),
      .dout(dm_dout)
  );

  MIO_BUS U_MIO(
      .mem_w(memwrite),
      .sw_i(sw_i),
      .cpu_data_out(cpu_data_out),
      .cpu_data_addr(cpu_data_addr),
      .ram_data_out(dm_dout),
      .cpu_data_in(cpu_data_in),
      .ram_data_in(dm_din),
      .ram_addr(ram_addr),
      .cpuseg7_data(cpuseg7_data),
      .ram_we(ram_we),
      .seg7_we(seg7_we)
  );

endmodule
