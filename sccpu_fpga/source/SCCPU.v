`include "ctrl_encode_def.v"
module rvsccpu(
    input         clk,
    input         reset,
    input  [31:0] inst_in,
    input  [31:0] Data_in,
    output [31:0] PC_out,
    output [31:0] Addr_out,
    output [31:0] Data_out,
    output        mem_w,
    input  [4:0]  reg_sel,
    output [31:0] reg_data
);

    wire        RegWrite;
    wire        ID_MemWrite;
    wire        ID_MemRead;
    wire [5:0]  EXTOp;
    wire [4:0]  ALUOp;
    wire [4:0]  NPCOp;
    wire [1:0]  WDSel;
    wire        ALUSrc;
    wire        Zero;

    wire [31:0] NPC;
    wire [31:0] NPC_raw;
    wire [31:0] npc_pc;
    wire [31:0] npc_imm;

    wire [31:0] instr;
    wire [4:0]  rs1, rs2, rd;
    wire [6:0]  Op, Funct7;
    wire [2:0]  Funct3;
    wire [11:0] iimm, simm, bimm;
    wire [19:0] uimm, jimm;
    wire [31:0] immout;

    wire [31:0] RD1, RD2;
    wire [31:0] WD;

    wire [31:0] A, B;
    wire [31:0] aluout;

    wire [4:0]  EX_rd, EX_rs1, EX_rs2;
    wire [31:0] EX_immout, EX_RD1, EX_RD2;
    wire        EX_RegWrite, EX_MemWrite, EX_MemRead;
    wire [4:0]  EX_ALUOp;
    wire [4:0]  EX_NPCOp_ctrl;
    wire [4:0]  EX_NPCOp;
    wire        EX_ALUSrc;
    wire [2:0]  EX_DMType;
    wire [1:0]  EX_WDSel;
    wire [31:0] EX_pc;

    wire [4:0]  MEM_rd, MEM_rs2;
    wire [31:0] MEM_pc, MEM_RD2, MEM_aluout;
    wire        MEM_RegWrite, MEM_MemWrite, MEM_MemRead;
    wire [2:0]  MEM_DMType;
    wire [1:0]  MEM_WDSel;

    wire [4:0]  WB_rd;
    wire [31:0] WB_pc, WB_aluout, WB_MemData;
    wire        WB_RegWrite;
    wire [1:0]  WB_WDSel;

    wire [31:0] alu_in1, alu_in2, memdata_wr;
    wire [31:0] mem_fwd_val, wb_fwd_val;
    wire        mem_can_fwd, wb_can_fwd;
    wire        mem_hit_rs1, mem_hit_rs2;
    wire        wb_hit_rs1, wb_hit_rs2;
    wire        load_use_stall;
    wire        ex_ctrl_flush;

    wire [63:0]  IF_ID_in, IF_ID_out;
    wire [193:0] ID_EX_payload, ID_EX_in, ID_EX_out;
    wire [145:0] EX_MEM_in, EX_MEM_out;
    wire [135:0] MEM_WB_in, MEM_WB_out;

    assign mem_w    = MEM_MemWrite;
    assign Addr_out = MEM_aluout;
    assign Data_out = memdata_wr;

    assign instr  = IF_ID_out[63:32];
    assign Op     = instr[6:0];
    assign Funct7 = instr[31:25];
    assign Funct3 = instr[14:12];
    assign rs1    = instr[19:15];
    assign rs2    = instr[24:20];
    assign rd     = instr[11:7];
    assign iimm   = instr[31:20];
    assign simm   = {instr[31:25], instr[11:7]};
    assign bimm   = {instr[31], instr[7], instr[30:25], instr[11:8]};
    assign uimm   = instr[31:12];
    assign jimm   = {instr[31], instr[19:12], instr[20], instr[30:21]};

    ctrl U_ctrl(
        .Op(Op), .Funct7(Funct7), .Funct3(Funct3), .Zero(Zero),
        .RegWrite(RegWrite), .MemWrite(ID_MemWrite), .MemRead(ID_MemRead),
        .EXTOp(EXTOp), .ALUOp(ALUOp), .NPCOp(NPCOp),
        .ALUSrc(ALUSrc), .WDSel(WDSel)
    );

    PC U_PC(.clk(~clk), .rst(reset), .NPC(NPC), .PC(PC_out));

    assign npc_pc  = (EX_NPCOp == `NPC_PLUS4) ? PC_out : EX_pc;
    assign npc_imm = (EX_NPCOp == `NPC_JALR) ? aluout : EX_immout;
    NPC U_NPC(.PC(npc_pc), .NPCOp(EX_NPCOp), .IMM(npc_imm), .NPC(NPC_raw));

    assign NPC = load_use_stall ? PC_out : NPC_raw;

    EXT U_EXT(
        .iimm(iimm), .simm(simm), .bimm(bimm),
        .uimm(uimm), .jimm(jimm),
        .EXTOp(EXTOp), .immout(immout)
    );

    RF U_RF(
        .clk(clk), .rst(reset),
        .RFWr(WB_RegWrite),
        .A1(rs1), .A2(rs2), .A3(WB_rd),
        .WD(WD),
        .RD1(RD1), .RD2(RD2),
        .reg_sel(reg_sel), .reg_data(reg_data)
    );

    alu U_alu(.A(A), .B(B), .ALUOp(EX_ALUOp), .C(aluout), .Zero(Zero));

    assign WD = (WB_WDSel == `WDSel_FromMEM) ? WB_MemData :
                (WB_WDSel == `WDSel_FromPC)  ? (WB_pc + 32'd4) :
                                                WB_aluout;

    assign load_use_stall = EX_MemRead & (EX_rd != 5'b0) &
                            ((EX_rd == rs1) | (EX_rd == rs2));

    wire ex_branch_taken = (EX_ALUOp == `ALUOp_sub) ? Zero : ~Zero;
    assign EX_NPCOp = (EX_NPCOp_ctrl == `NPC_BRANCH) ?
                      (ex_branch_taken ? `NPC_BRANCH : `NPC_PLUS4) :
                      EX_NPCOp_ctrl;

    assign ex_ctrl_flush = (EX_NPCOp != `NPC_PLUS4);

    assign mem_can_fwd  = MEM_RegWrite & (MEM_rd != 5'b0) & ~MEM_MemRead;
    assign mem_hit_rs1  = mem_can_fwd & (MEM_rd == EX_rs1);
    assign mem_hit_rs2  = mem_can_fwd & (MEM_rd == EX_rs2);
    assign mem_fwd_val  = (MEM_WDSel == `WDSel_FromPC) ? (MEM_pc + 32'd4) : MEM_aluout;

    assign wb_can_fwd   = WB_RegWrite & (WB_rd != 5'b0);
    assign wb_hit_rs1   = wb_can_fwd & (WB_rd == EX_rs1) & ~mem_hit_rs1;
    assign wb_hit_rs2   = wb_can_fwd & (WB_rd == EX_rs2) & ~mem_hit_rs2;
    assign wb_fwd_val   = WD;

    assign alu_in1 = mem_hit_rs1 ? mem_fwd_val :
                     wb_hit_rs1  ? wb_fwd_val  :
                                   EX_RD1;
    assign alu_in2 = mem_hit_rs2 ? mem_fwd_val :
                     wb_hit_rs2  ? wb_fwd_val  :
                                   EX_RD2;

    assign memdata_wr = (WB_RegWrite & (WB_rd != 5'b0) & (WB_rd == MEM_rs2)) ?
                        wb_fwd_val : MEM_RD2;

    assign A = alu_in1;
    assign B = EX_ALUSrc ? EX_immout : alu_in2;

    assign IF_ID_in[31:0]  = load_use_stall ? IF_ID_out[31:0]  : PC_out;
    assign IF_ID_in[63:32] = ex_ctrl_flush  ? 32'h00000013 :
                             load_use_stall ? IF_ID_out[63:32] :
                                              inst_in;
    pl_reg_fpga #(.WIDTH(64)) IF_ID (
        .clk(~clk), .rst(reset), .in(IF_ID_in), .out(IF_ID_out)
    );

    assign ID_EX_payload[31:0]    = IF_ID_out[31:0];
    assign ID_EX_payload[36:32]   = rd;
    assign ID_EX_payload[41:37]   = rs1;
    assign ID_EX_payload[46:42]   = rs2;
    assign ID_EX_payload[78:47]   = immout;
    assign ID_EX_payload[110:79]  = RD1;
    assign ID_EX_payload[142:111] = RD2;
    assign ID_EX_payload[143]     = RegWrite;
    assign ID_EX_payload[144]     = ID_MemWrite;
    assign ID_EX_payload[149:145] = ALUOp;
    assign ID_EX_payload[154:150] = NPCOp;
    assign ID_EX_payload[155]     = ALUSrc;
    assign ID_EX_payload[158:156] = 3'b000;
    assign ID_EX_payload[160:159] = WDSel;
    assign ID_EX_payload[161]     = ID_MemRead;
    assign ID_EX_payload[193:162] = IF_ID_out[63:32];

    assign ID_EX_in = (load_use_stall | ex_ctrl_flush) ? 194'b0 : ID_EX_payload;

    pl_reg_fpga #(.WIDTH(194)) ID_EX (
        .clk(~clk), .rst(reset), .in(ID_EX_in), .out(ID_EX_out)
    );

    assign EX_pc         = ID_EX_out[31:0];
    assign EX_rd         = ID_EX_out[36:32];
    assign EX_rs1        = ID_EX_out[41:37];
    assign EX_rs2        = ID_EX_out[46:42];
    assign EX_immout     = ID_EX_out[78:47];
    assign EX_RD1        = ID_EX_out[110:79];
    assign EX_RD2        = ID_EX_out[142:111];
    assign EX_RegWrite   = ID_EX_out[143];
    assign EX_MemWrite   = ID_EX_out[144];
    assign EX_ALUOp      = ID_EX_out[149:145];
    assign EX_NPCOp_ctrl = ID_EX_out[154:150];
    assign EX_ALUSrc     = ID_EX_out[155];
    assign EX_DMType     = ID_EX_out[158:156];
    assign EX_WDSel      = ID_EX_out[160:159];
    assign EX_MemRead    = ID_EX_out[161];

    assign EX_MEM_in[31:0]    = EX_pc;
    assign EX_MEM_in[36:32]   = EX_rd;
    assign EX_MEM_in[68:37]   = alu_in2;
    assign EX_MEM_in[100:69]  = aluout;
    assign EX_MEM_in[101]     = EX_RegWrite;
    assign EX_MEM_in[102]     = EX_MemWrite;
    assign EX_MEM_in[105:103] = EX_DMType;
    assign EX_MEM_in[107:106] = EX_WDSel;
    assign EX_MEM_in[112:108] = EX_rs2;
    assign EX_MEM_in[113]     = EX_MemRead;
    assign EX_MEM_in[145:114] = ID_EX_out[193:162];

    pl_reg_fpga #(.WIDTH(146)) EX_MEM (
        .clk(~clk), .rst(reset), .in(EX_MEM_in), .out(EX_MEM_out)
    );

    assign MEM_pc       = EX_MEM_out[31:0];
    assign MEM_rd       = EX_MEM_out[36:32];
    assign MEM_RD2      = EX_MEM_out[68:37];
    assign MEM_aluout   = EX_MEM_out[100:69];
    assign MEM_RegWrite = EX_MEM_out[101];
    assign MEM_MemWrite = EX_MEM_out[102];
    assign MEM_DMType   = EX_MEM_out[105:103];
    assign MEM_WDSel    = EX_MEM_out[107:106];
    assign MEM_rs2      = EX_MEM_out[112:108];
    assign MEM_MemRead  = EX_MEM_out[113];

    assign MEM_WB_in[31:0]    = MEM_pc;
    assign MEM_WB_in[36:32]   = MEM_rd;
    assign MEM_WB_in[68:37]   = MEM_aluout;
    assign MEM_WB_in[100:69]  = Data_in;
    assign MEM_WB_in[101]     = MEM_RegWrite;
    assign MEM_WB_in[103:102] = MEM_WDSel;
    assign MEM_WB_in[135:104] = EX_MEM_out[145:114];

    pl_reg_fpga #(.WIDTH(136)) MEM_WB (
        .clk(~clk), .rst(reset), .in(MEM_WB_in), .out(MEM_WB_out)
    );

    assign WB_pc       = MEM_WB_out[31:0];
    assign WB_rd       = MEM_WB_out[36:32];
    assign WB_aluout   = MEM_WB_out[68:37];
    assign WB_MemData  = MEM_WB_out[100:69];
    assign WB_RegWrite = MEM_WB_out[101];
    assign WB_WDSel    = MEM_WB_out[103:102];

endmodule

module SCCPU(
    input         clk,
    input         reset,
    input  [31:0] inst_in,
    input  [31:0] Data_in,
    output [31:0] PC_out,
    output [31:0] Addr_out,
    output [31:0] Data_out,
    output        mem_w,
    input  [4:0]  reg_sel,
    output [31:0] reg_data
);
    rvsccpu U_CPU(
        .clk(clk),
        .reset(reset),
        .inst_in(inst_in),
        .Data_in(Data_in),
        .PC_out(PC_out),
        .Addr_out(Addr_out),
        .Data_out(Data_out),
        .mem_w(mem_w),
        .reg_sel(reg_sel),
        .reg_data(reg_data)
    );
endmodule

module pl_reg_fpga #(parameter WIDTH = 8)(
    input              clk,
    input              rst,
    input  [WIDTH-1:0] in,
    output reg [WIDTH-1:0] out
);
  always @(posedge clk or posedge rst) begin
    if (rst)
      out <= {WIDTH{1'b0}};
    else
      out <= in;
  end
endmodule
