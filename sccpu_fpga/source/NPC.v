`include "ctrl_encode_def.v"

module NPC(PC, NPCOp, IMM, NPC);
   input  [31:0] PC;
   input  [4:0]  NPCOp;
   input  [31:0] IMM;
   output reg [31:0] NPC;

   always @(*) begin
      case (NPCOp)
         `NPC_PLUS4:  NPC = PC + 32'd4;
         `NPC_BRANCH: NPC = PC + IMM;
         `NPC_JUMP:   NPC = PC + IMM;
         `NPC_JALR:   NPC = {IMM[31:1], 1'b0};
         default:     NPC = PC + 32'd4;
      endcase
   end

endmodule
