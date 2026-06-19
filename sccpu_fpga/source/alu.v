`include "ctrl_encode_def.v"
module alu(A, B, ALUOp, C, Zero);
   input  [31:0] A, B;
   input  [4:0]  ALUOp;
   output reg [31:0] C;
   output Zero;

   always @(*) begin
      case (ALUOp)
         `ALUOp_lui:  C = B;
         `ALUOp_add:  C = A + B;
         `ALUOp_sub:  C = A - B;
         `ALUOp_xor:  C = A ^ B;
         `ALUOp_or:   C = A | B;
         `ALUOp_and:  C = A & B;
         `ALUOp_sll:  C = A << B[4:0];
         `ALUOp_srl:  C = {1'b0, A} >> B[4:0];
         `ALUOp_sra:  C = $signed(A) >>> B[4:0];
         `ALUOp_slt:  C = ($signed(A) < $signed(B)) ? 32'd1 : 32'd0;
         `ALUOp_sltu: C = ({1'b0, A} < {1'b0, B}) ? 32'd1 : 32'd0;
         `ALUOp_bne:  C = (A != B) ? 32'd1 : 32'd0;
         `ALUOp_blt:  C = ($signed(A) < $signed(B)) ? 32'd1 : 32'd0;
         `ALUOp_bge:  C = ($signed(A) >= $signed(B)) ? 32'd1 : 32'd0;
         `ALUOp_bltu: C = ({1'b0, A} < {1'b0, B}) ? 32'd1 : 32'd0;
         `ALUOp_bgeu: C = ({1'b0, A} >= {1'b0, B}) ? 32'd1 : 32'd0;
         default:     C = 32'b0;
      endcase
   end

   assign Zero = (C == 32'b0);
endmodule
