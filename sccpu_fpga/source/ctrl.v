`include "ctrl_encode_def.v"

module ctrl(
    Op, Funct7, Funct3, Zero,
    RegWrite, MemWrite, MemRead,
    EXTOp, ALUOp, NPCOp,
    ALUSrc, WDSel
);

   input  [6:0] Op;
   input  [6:0] Funct7;
   input  [2:0] Funct3;
   input        Zero;

   output       RegWrite;
   output       MemWrite;
   output       MemRead;
   output [5:0] EXTOp;
   output [4:0] ALUOp;
   output [4:0] NPCOp;
   output       ALUSrc;
   output [1:0] WDSel;

   wire funct7_0 = (Funct7 == 7'b0000000);
   wire funct7_1 = (Funct7 == 7'b0100000);

   wire LUI      = (Op == 7'b0110111);
   wire rtype    = (Op == 7'b0110011);
   wire itype_l  = (Op == 7'b0000011);
   wire itype_r  = (Op == 7'b0010011);
   wire stype    = (Op == 7'b0100011);
   wire sbtype   = (Op == 7'b1100011);
   wire i_jal    = (Op == 7'b1101111);
   wire i_jalr   = (Op == 7'b1100111) & (Funct3 == 3'b000);

   wire i_add  = rtype & funct7_0 & (Funct3 == 3'b000);
   wire i_sub  = rtype & funct7_1 & (Funct3 == 3'b000);
   wire i_sll  = rtype & funct7_0 & (Funct3 == 3'b001);
   wire i_slt  = rtype & funct7_0 & (Funct3 == 3'b010);
   wire i_sltu = rtype & funct7_0 & (Funct3 == 3'b011);
   wire i_xor  = rtype & funct7_0 & (Funct3 == 3'b100);
   wire i_srl  = rtype & funct7_0 & (Funct3 == 3'b101);
   wire i_sra  = rtype & funct7_1 & (Funct3 == 3'b101);
   wire i_or   = rtype & funct7_0 & (Funct3 == 3'b110);
   wire i_and  = rtype & funct7_0 & (Funct3 == 3'b111);

   wire i_lw   = itype_l & (Funct3 == 3'b010);

   wire i_addi  = itype_r & (Funct3 == 3'b000);
   wire i_slli  = itype_r & funct7_0 & (Funct3 == 3'b001);
   wire i_slti  = itype_r & (Funct3 == 3'b010);
   wire i_sltiu = itype_r & (Funct3 == 3'b011);
   wire i_xori  = itype_r & (Funct3 == 3'b100);
   wire i_srli  = itype_r & funct7_0 & (Funct3 == 3'b101);
   wire i_srai  = itype_r & funct7_1 & (Funct3 == 3'b101);
   wire i_ori   = itype_r & (Funct3 == 3'b110);
   wire i_andi  = itype_r & (Funct3 == 3'b111);

   wire i_sw   = stype & (Funct3 == 3'b010);

   wire i_beq  = sbtype & (Funct3 == 3'b000);
   wire i_bne  = sbtype & (Funct3 == 3'b001);
   wire i_blt  = sbtype & (Funct3 == 3'b100);
   wire i_bge  = sbtype & (Funct3 == 3'b101);
   wire i_bltu = sbtype & (Funct3 == 3'b110);
   wire i_bgeu = sbtype & (Funct3 == 3'b111);

   assign RegWrite = LUI | rtype | itype_l | itype_r | i_jal | i_jalr;

   assign MemWrite = i_sw;
   assign MemRead  = i_lw;

   assign ALUSrc = LUI | itype_l | itype_r | i_sw | i_jalr;

   assign EXTOp = (i_slli | i_srli | i_srai)                                            ? `EXT_CTRL_ITYPE_SHAMT :
                  (i_addi | i_slti | i_sltiu | i_xori | i_ori | i_andi | i_lw | i_jalr) ? `EXT_CTRL_ITYPE :
                  i_sw                                                                    ? `EXT_CTRL_STYPE :
                  sbtype                                                                  ? `EXT_CTRL_BTYPE :
                  LUI                                                                     ? `EXT_CTRL_UTYPE :
                  i_jal                                                                   ? `EXT_CTRL_JTYPE :
                                                                                           6'b0;

   assign WDSel = i_lw             ? `WDSel_FromMEM :
                  (i_jal | i_jalr) ? `WDSel_FromPC  :
                                     `WDSel_FromALU;

   assign NPCOp = sbtype ? `NPC_BRANCH :
                  i_jal  ? `NPC_JUMP   :
                  i_jalr ? `NPC_JALR   :
                           `NPC_PLUS4;

   assign ALUOp = LUI                                      ? `ALUOp_lui  :
                  (i_add | i_addi | i_lw | i_sw | i_jalr) ? `ALUOp_add  :
                  (i_sub | i_beq)                         ? `ALUOp_sub  :
                  i_bne                                   ? `ALUOp_bne  :
                  i_blt                                   ? `ALUOp_blt  :
                  i_bge                                   ? `ALUOp_bge  :
                  i_bltu                                  ? `ALUOp_bltu :
                  i_bgeu                                  ? `ALUOp_bgeu :
                  (i_slt  | i_slti)                       ? `ALUOp_slt  :
                  (i_sltu | i_sltiu)                      ? `ALUOp_sltu :
                  (i_xor  | i_xori)                       ? `ALUOp_xor  :
                  (i_or   | i_ori)                        ? `ALUOp_or   :
                  (i_and  | i_andi)                       ? `ALUOp_and  :
                  (i_sll  | i_slli)                       ? `ALUOp_sll  :
                  (i_srl  | i_srli)                       ? `ALUOp_srl  :
                  (i_sra  | i_srai)                       ? `ALUOp_sra  :
                                                            `ALUOp_nop;

endmodule
