`include "ctrl_encode_def.v"

module ctrl(Op, Funct7, Funct3, Zero,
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

   wire LUI = ~Op[6]&Op[5]&Op[4]&~Op[3]&Op[2]&Op[1]&Op[0];

   wire rtype  = ~Op[6]&Op[5]&Op[4]&~Op[3]&~Op[2]&Op[1]&Op[0];
   wire i_add  = rtype& ~Funct7[6]&~Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0]&~Funct3[2]&~Funct3[1]&~Funct3[0];
   wire i_sub  = rtype& ~Funct7[6]& Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0]&~Funct3[2]&~Funct3[1]&~Funct3[0];
   wire i_slt  = rtype& ~Funct7[6]&~Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0]&~Funct3[2]& Funct3[1]&~Funct3[0];
   wire i_sltu = rtype& ~Funct7[6]&~Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0]&~Funct3[2]& Funct3[1]& Funct3[0];
   wire i_or   = rtype& ~Funct7[6]&~Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0]& Funct3[2]& Funct3[1]&~Funct3[0];
   wire i_and  = rtype& ~Funct7[6]&~Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0]& Funct3[2]& Funct3[1]& Funct3[0];
   wire i_xor  = rtype& ~Funct7[6]&~Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0]& Funct3[2]&~Funct3[1]&~Funct3[0];
   wire i_sll  = rtype& ~Funct7[6]&~Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0]&~Funct3[2]&~Funct3[1]& Funct3[0];
   wire i_srl  = rtype& ~Funct7[6]&~Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0]& Funct3[2]&~Funct3[1]& Funct3[0];
   wire i_sra  = rtype& ~Funct7[6]& Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0]& Funct3[2]&~Funct3[1]& Funct3[0];

   wire itype_l  = ~Op[6]&~Op[5]&~Op[4]&~Op[3]&~Op[2]&Op[1]&Op[0];
   wire i_lw = itype_l&~Funct3[2]& Funct3[1]&~Funct3[0];

   wire itype_r  = ~Op[6]&~Op[5]&Op[4]&~Op[3]&~Op[2]&Op[1]&Op[0];
   wire i_addi  =  itype_r& ~Funct3[2]& ~Funct3[1]& ~Funct3[0];
   wire i_slli  =  itype_r& ~Funct3[2]& ~Funct3[1]& Funct3[0]& ~Funct7[6]&~Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0];
   wire i_slti  =  itype_r& ~Funct3[2]& Funct3[1]& ~Funct3[0];
   wire i_sltiu =  itype_r& ~Funct3[2]& Funct3[1]& Funct3[0];
   wire i_xori  =  itype_r& Funct3[2]& ~Funct3[1]& ~Funct3[0];
   wire i_srli  =  itype_r& Funct3[2]& ~Funct3[1]& Funct3[0]& ~Funct7[6]&~Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0];
   wire i_srai  =  itype_r& Funct3[2]& ~Funct3[1]& Funct3[0]& ~Funct7[6]& Funct7[5]&~Funct7[4]&~Funct7[3]&~Funct7[2]&~Funct7[1]&~Funct7[0];
   wire i_ori   =  itype_r& Funct3[2]& Funct3[1]& ~Funct3[0];
   wire i_andi  =  itype_r& Funct3[2]& Funct3[1]& Funct3[0];

   wire sbtype  = Op[6]&Op[5]&~Op[4]&~Op[3]&~Op[2]&Op[1]&Op[0];
   wire i_beq  = sbtype& ~Funct3[2]& ~Funct3[1]&~Funct3[0];
   wire i_bne  = sbtype& ~Funct3[2]& ~Funct3[1]& Funct3[0];
   wire i_blt  = sbtype& Funct3[2]& ~Funct3[1]&~Funct3[0];
   wire i_bltu = sbtype& Funct3[2]& Funct3[1]&~Funct3[0];
   wire i_bge  = sbtype& Funct3[2]& ~Funct3[1]& Funct3[0];
   wire i_bgeu = sbtype& Funct3[2]& Funct3[1]& Funct3[0];

   wire jal = Op[6]&Op[5]&~Op[4]&Op[3]&Op[2]&Op[1]&Op[0];

   wire jalr = Op[6]&Op[5]&~Op[4]&~Op[3]&Op[2]&Op[1]&Op[0];

   wire stype  = ~Op[6]&Op[5]&~Op[4]&~Op[3]&~Op[2]&Op[1]&Op[0];
   wire i_sw   =  stype& ~Funct3[2]& Funct3[1]&~Funct3[0];

   assign RegWrite   = rtype | itype_r | LUI | itype_l | jal | jalr;

   assign MemWrite   = stype;

   assign MemRead    = itype_l;

   assign ALUSrc     = itype_r | stype | LUI | itype_l | jalr;

   assign EXTOp[5]    = 0;
   assign EXTOp[4]    = itype_r | itype_l | jalr;
   assign EXTOp[3]    = stype;
   assign EXTOp[2]    = sbtype;
   assign EXTOp[1]    = LUI;
   assign EXTOp[0]    = jal;

   assign WDSel[1] = jal | jalr;
   assign WDSel[0] = itype_l;

   assign NPCOp[4] = i_bne;
   assign NPCOp[3] = i_blt | i_bltu | i_bge | i_bgeu;
   assign NPCOp[2] = jalr;
   assign NPCOp[1] = jal;
   assign NPCOp[0] = i_beq;

   assign ALUOp[4] = i_srl | i_sra | i_srli | i_srai;
   assign ALUOp[3] = i_and | i_andi | i_or | i_ori | i_sll | i_slli | i_xor | i_xori
                    | i_slt | i_slti | i_sltu | i_sltiu | i_bltu | i_bgeu;
   assign ALUOp[2] = i_and | i_andi | i_or | i_ori | i_sub | i_beq | i_bne | i_sll | i_slli
                    | i_xor | i_xori | i_blt | i_bge;
   assign ALUOp[1] = i_addi | i_add | i_and | i_andi | i_sll | i_slli | itype_l | stype
                    | i_slt | i_slti | i_sltu | i_sltiu | jalr | i_blt | i_bge;
   assign ALUOp[0] = i_addi | i_add | i_or | i_ori | LUI | i_sll | i_slli | i_sra | i_srai
                      | itype_l | stype | jalr | i_sltu | i_sltiu | i_bge | i_bgeu;

endmodule
