`include "ctrl_encode_def.v"

module NPC( PC, NPCOp, IMM, RS1, NPC );
   input  [31:0] PC;
   input  [2:0]  NPCOp;
   input  [31:0] IMM;
   input  [31:0] RS1;
   output reg [31:0] NPC;

   wire [31:0] PCPLUS4;
   assign PCPLUS4 = PC + 4;

   always @(*) begin
      case (NPCOp)

          `NPC_PLUS4:  NPC = PCPLUS4;

          `NPC_BRANCH: NPC = PC+IMM;

          `NPC_JUMP:   NPC = PC+IMM;

          `NPC_JALR:   NPC = (RS1 + IMM) & 32'hffff_fffe;

          default:     NPC = PCPLUS4;
      endcase
   end

endmodule
