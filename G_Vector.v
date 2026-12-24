module Vector_G (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] cos_q2,
    input  wire [31:0] cos_q2_q3,
    output wire        done,
    output wire [31:0] G1,
    output wire [31:0] G2,
    output wire [31:0] G3
);
    localparam [31:0] KG1 = 32'h3efb22d1; // 0.4905
    localparam [31:0] KG2 = 32'h3dc8e8a7; // 0.0981

    wire [31:0] p1, p2;
    wire done_p1, done_p2;

    assign G1 = 32'h00000000;
    assign G3 = p2;

    // Etapa 1: Multiplicaciones en paralelo
    fp_unit #(.OP(4'd4)) mult_g1 (
        .clk(clk), .rst_n(rst_n), .start(start),
        .a(KG1), .b(cos_q2), .done(done_p1), .result(p1)
    );

    fp_unit #(.OP(4'd4)) mult_g2 (
        .clk(clk), .rst_n(rst_n), .start(start),
        .a(KG2), .b(cos_q2_q3), .done(done_p2), .result(p2)
    );

    // Etapa 2: Suma G2 = p1 + p2 (inicia en cuanto ambos productos terminan)
    fp_unit #(.OP(4'd5)) add_g2 (
        .clk(clk), .rst_n(rst_n), .start(done_p1 & done_p2),
        .a(p1), .b(p2), .done(done), .result(G2)
    );
endmodule