module imem #(
    parameter MEMFILE = "Test_30_Instr.dat"
)(
    input  [6:0]  a,
    output [31:0] spo
);

  reg [31:0] rom[0:255];
  integer i;

  initial begin
    for (i = 0; i < 256; i = i + 1)
      rom[i] = 32'h00000013;

    $readmemh(MEMFILE, rom);
  end

  assign spo = rom[a];

endmodule
