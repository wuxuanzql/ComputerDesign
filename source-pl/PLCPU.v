`include "ctrl_encode_def.v"
module PLCPU(
    input         clk,
    input         reset,
    input  [31:0] inst_in,
    input  [31:0] Data_in,
    output [31:0] PC_out,
    output [31:0] Addr_out,
    output [31:0] Data_out,
    output        mem_w,
    output        mem_r
);

    wire        RegWrite;
    wire [5:0]  EXTOp;
    wire [4:0]  ALUOp;
    wire [4:0]  NPCOp;
    wire [1:0]  WDSel;

    wire        ALUSrc;
    wire        Zero;
    wire [31:0] NPC;

    wire [4:0]  rs1;
    wire [4:0]  rs2;
    wire [4:0]  rd;
    wire [6:0]  Op;
    wire [6:0]  Funct7;
    wire [2:0]  Funct3;
    wire [11:0] Imm12;
    wire [31:0] Imm32;
    wire [19:0] IMM;
    wire [4:0]  A3;
    reg  [31:0] WD;
    reg  [31:0] memdata_wr;
    wire [31:0] RD1, RD2;
    wire [31:0] A, B;

    wire [4:0]  iimm_shamt;
    wire [11:0] iimm, simm, bimm;
    wire [19:0] uimm, jimm;
    wire [31:0] immout;
    wire [2:0]  EX_DMType;
    wire [2:0]  MEM_DMType;

    wire [4:0]  EX_rd;
    wire [4:0]  EX_rs1;
    wire [4:0]  EX_rs2;
    wire [31:0] EX_immout;
    wire [31:0] EX_RD1;
    wire [31:0] EX_RD2;
    wire        EX_RegWrite;
    wire        EX_MemWrite;
    wire        EX_MemRead;
    wire [4:0]  EX_ALUOp;
    wire [4:0]  EX_NPCOp;
    wire        EX_ALUSrc;
    wire [1:0]  EX_WDSel;
    wire [31:0] EX_pc;

    wire [4:0]  MEM_rd;
    wire [4:0]  MEM_rs2;
    wire [31:0] MEM_RD2;
    wire [31:0] MEM_aluout;
    wire        MEM_RegWrite;
    wire        MEM_MemWrite;
    wire        MEM_MemRead;
    wire [1:0]  MEM_WDSel;

    assign mem_w = MEM_MemWrite;
    assign mem_r = MEM_MemRead;

    wire [4:0]  WB_rd;
    wire [31:0] WB_aluout;
    wire [31:0] WB_MemData;
    wire        WB_RegWrite;
    wire [1:0]  WB_WDSel;
    wire [31:0] WB_pc;

    wire [31:0] aluout;
    assign Addr_out = MEM_aluout;
    assign Data_out = memdata_wr;

    wire [31:0] instr;

    assign iimm_shamt = instr[24:20];
    assign iimm      = instr[31:20];
    assign simm      = {instr[31:25], instr[11:7]};
    assign bimm      = {instr[31], instr[7], instr[30:25], instr[11:8]};
    assign uimm      = instr[31:12];
    assign jimm      = {instr[31], instr[19:12], instr[20], instr[30:21]};

    assign Op     = instr[6:0];
    assign Funct7 = instr[31:25];
    assign Funct3 = instr[14:12];
    assign rs1    = instr[19:15];
    assign rs2    = instr[24:20];
    assign rd     = instr[11:7];
    assign Imm12  = instr[31:20];
    assign IMM    = instr[31:12];

    wire ID_MemWrite;
    wire ID_MemRead;

    ctrl U_ctrl(
        .Op(Op), .Funct7(Funct7), .Funct3(Funct3), .Zero(Zero),
        .RegWrite(RegWrite), .MemWrite(ID_MemWrite), .MemRead(ID_MemRead),
        .EXTOp(EXTOp), .ALUOp(ALUOp), .NPCOp(NPCOp),
        .ALUSrc(ALUSrc), .WDSel(WDSel)
    );

    PC U_PC(.clk(~clk), .rst(reset), .NPC(NPC), .PC(PC_out));

    NPC U_NPC(
        .PC(PC_out), .NPCOp(EX_NPCOp),
        .JumpPC(EX_pc), .IMM(EX_immout), .RS1(alu_in1), .NPC(NPC)
    );

    EXT U_EXT(
        .iimm(iimm), .simm(simm), .bimm(bimm),
        .uimm(uimm), .jimm(jimm), .EXTOp(EXTOp), .immout(immout)
    );

    RF U_RF(
        .clk(clk), .rst(reset),
        .RFWr(WB_RegWrite),
        .A1(rs1), .A2(rs2), .A3(WB_rd),
        .WD(WD),
        .RD1(RD1), .RD2(RD2)
    );

    alu U_alu(.A(A), .B(B), .ALUOp(EX_ALUOp), .C(aluout), .Zero(Zero));

    always @(*)
    begin
        case(WB_WDSel)
            `WDSel_FromALU: WD <= WB_aluout;
            `WDSel_FromMEM: WD <= WB_MemData;
            `WDSel_FromPC:  WD <= WB_pc + 4;
        endcase
    end

    reg [31:0] alu_in1;
    reg [31:0] alu_in2;

    // Forwarding: MEM result has priority over WB result.
    always @(*)
    begin

        alu_in1 = EX_RD1;
        alu_in2 = EX_RD2;

        if (MEM_RegWrite && (MEM_rd != 5'b0) && (MEM_rd == EX_rs1))
            alu_in1 = MEM_aluout;
        if (MEM_RegWrite && (MEM_rd != 5'b0) && (MEM_rd == EX_rs2))
            alu_in2 = MEM_aluout;

        if (WB_RegWrite && (WB_rd != 5'b0) && (WB_rd == EX_rs1)
            && !(MEM_RegWrite && (MEM_rd != 5'b0) && (MEM_rd == EX_rs1)))
            alu_in1 = WD;
        if (WB_RegWrite && (WB_rd != 5'b0) && (WB_rd == EX_rs2)
            && !(MEM_RegWrite && (MEM_rd != 5'b0) && (MEM_rd == EX_rs2)))
            alu_in2 = WD;
    end

    always @(*)
        memdata_wr <= MEM_RD2;

    assign A = alu_in1;
    assign B = (EX_ALUSrc) ? EX_immout : alu_in2;

    wire id_beq, id_bne, id_other_br, id_jal, id_jalr;
    wire ex_beq_taken, ex_bne_taken, ex_other_br_taken, ex_branch_taken;

    // Branch and jump are resolved in EX, then younger instructions are flushed.
    assign id_beq      = ID_EX_out[150];
    assign id_bne      = ID_EX_out[154];
    assign id_other_br = ID_EX_out[153];
    assign id_jal      = ID_EX_out[151];
    assign id_jalr     = ID_EX_out[152];

    assign ex_beq_taken      = id_beq &  Zero;
    assign ex_bne_taken      = id_bne & ~Zero;
    assign ex_other_br_taken = id_other_br & Zero;
    assign ex_branch_taken   = ex_beq_taken | ex_bne_taken | ex_other_br_taken;

    assign EX_NPCOp = {2'b00, id_jalr, id_jal, ex_branch_taken};

    wire jump_flush, branch_flush, jalr_flush, pipe_flush;
    assign jump_flush   = (EX_NPCOp == `NPC_JUMP);
    assign branch_flush = (EX_NPCOp == `NPC_BRANCH);
    assign jalr_flush   = (EX_NPCOp == `NPC_JALR);
    assign pipe_flush   = jump_flush | branch_flush | jalr_flush;

    // IF/ID pipeline register.
    wire [63:0] IF_ID_raw_in;
    wire [63:0] IF_ID_in;
    assign IF_ID_raw_in[31:0]  = PC_out;
    assign IF_ID_raw_in[63:32] = inst_in;
    assign IF_ID_in = pipe_flush ? 64'b0 : IF_ID_raw_in;

    wire [63:0] IF_ID_out;
    assign instr = IF_ID_out[63:32];
    pl_reg #(.WIDTH(64))
    IF_ID (
        .clk(~clk), .rst(reset),
        .in(IF_ID_in), .out(IF_ID_out)
    );

    // ID/EX pipeline register.
    wire [193:0] ID_EX_raw_in;
    wire [193:0] ID_EX_in;

    assign ID_EX_raw_in[31:0]    = IF_ID_out[31:0];
    assign ID_EX_raw_in[36:32]   = rd;
    assign ID_EX_raw_in[41:37]   = rs1;
    assign ID_EX_raw_in[46:42]   = rs2;
    assign ID_EX_raw_in[78:47]   = immout;
    assign ID_EX_raw_in[110:79]  = RD1;
    assign ID_EX_raw_in[142:111] = RD2;
    assign ID_EX_raw_in[143]     = RegWrite;
    assign ID_EX_raw_in[144]     = ID_MemWrite;
    assign ID_EX_raw_in[149:145] = ALUOp;
    assign ID_EX_raw_in[154:150] = NPCOp;
    assign ID_EX_raw_in[155]     = ALUSrc;
    assign ID_EX_raw_in[158:156] = 3'b000;
    assign ID_EX_raw_in[160:159] = WDSel;
    assign ID_EX_raw_in[161]     = ID_MemRead;
    assign ID_EX_raw_in[193:162] = IF_ID_out[63:32];
    assign ID_EX_in = pipe_flush ? 194'b0 : ID_EX_raw_in;

    wire [193:0] ID_EX_out;

    assign EX_rd       = ID_EX_out[36:32];
    assign EX_rs1      = ID_EX_out[41:37];
    assign EX_rs2      = ID_EX_out[46:42];
    assign EX_immout   = ID_EX_out[78:47];
    assign EX_RD1      = ID_EX_out[110:79];
    assign EX_RD2      = ID_EX_out[142:111];
    assign EX_RegWrite = ID_EX_out[143];
    assign EX_MemWrite = ID_EX_out[144];
    assign EX_ALUOp    = ID_EX_out[149:145];
    assign EX_ALUSrc   = ID_EX_out[155];
    assign EX_DMType   = ID_EX_out[158:156];
    assign EX_WDSel    = ID_EX_out[160:159];
    assign EX_MemRead  = ID_EX_out[161];
    assign EX_pc       = ID_EX_out[31:0];

    pl_reg #(.WIDTH(194))
    ID_EX (
        .clk(~clk), .rst(reset),
        .in(ID_EX_in), .out(ID_EX_out)
    );

    // EX/MEM pipeline register.
    wire [145:0] EX_MEM_in;

    assign EX_MEM_in[31:0]    = ID_EX_out[31:0];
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

    wire [145:0] EX_MEM_out;

    assign MEM_rd       = EX_MEM_out[36:32];
    assign MEM_RD2      = EX_MEM_out[68:37];
    assign MEM_aluout   = EX_MEM_out[100:69];
    assign MEM_RegWrite = EX_MEM_out[101];
    assign MEM_MemWrite = EX_MEM_out[102];
    assign MEM_DMType   = EX_MEM_out[105:103];
    assign MEM_WDSel    = EX_MEM_out[107:106];
    assign MEM_rs2      = EX_MEM_out[112:108];
    assign MEM_MemRead  = EX_MEM_out[113];

    pl_reg #(.WIDTH(146))
    EX_MEM (
        .clk(~clk), .rst(reset),
        .in(EX_MEM_in), .out(EX_MEM_out)
    );

    // MEM/WB pipeline register.
    wire [135:0] MEM_WB_in;
    wire [31:0]  WB_inst;

    assign MEM_WB_in[31:0]    = EX_MEM_out[31:0];
    assign MEM_WB_in[36:32]   = MEM_rd;
    assign MEM_WB_in[68:37]   = MEM_aluout;
    assign MEM_WB_in[100:69]  = Data_in;
    assign MEM_WB_in[101]     = MEM_RegWrite;
    assign MEM_WB_in[103:102] = MEM_WDSel;
    assign MEM_WB_in[135:104] = EX_MEM_out[145:114];

    wire [135:0] MEM_WB_out;

    assign WB_pc       = MEM_WB_out[31:0];
    assign WB_rd       = MEM_WB_out[36:32];
    assign WB_aluout   = MEM_WB_out[68:37];
    assign WB_MemData  = MEM_WB_out[100:69];
    assign WB_RegWrite = MEM_WB_out[101];
    assign WB_WDSel    = MEM_WB_out[103:102];
    assign WB_inst     = MEM_WB_out[135:104];

    pl_reg #(.WIDTH(136))
    MEM_WB (
        .clk(~clk), .rst(reset),
        .in(MEM_WB_in), .out(MEM_WB_out)
    );

endmodule
