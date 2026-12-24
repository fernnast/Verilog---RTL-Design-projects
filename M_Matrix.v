module Matriz_M (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] cos_q3,
    input  wire [31:0] cos_2q2,
    input  wire [31:0] cos_q3_2q2,
    input  wire [31:0] cos_2q3_2q2,
    output wire        done,
    output wire [31:0] M11, M12, M13,
    output wire [31:0] M21, M22, M23,
    output wire [31:0] M31, M32, M33
);
    localparam [31:0] KM_33     = 32'h3a98f5c3; // 0.001167
    localparam [31:0] KM_23     = 32'h3b23d70a; // 0.0025
    localparam [31:0] TWO_KM23  = 32'h3ba3d70a; // 0.0050
    localparam [31:0] KM_22     = 32'h3c323467; // 0.010876
    localparam [31:0] KM_11_0   = 32'h3bb89937; // 0.00563325
    localparam [31:0] KM_11_c2  = 32'h3b99999a; // 0.0046875
    localparam [31:0] KM_11_c23 = 32'h3a03126f; // 0.0005

    assign M12 = 32'h0; assign M13 = 32'h0;
    assign M21 = 32'h0; assign M31 = 32'h0;
    assign M33 = KM_33;
    assign M32 = M23;

    wire [31:0] t_km23_c3, t_2_km23_c3, t_c2, t_c23, t_c3_2q2;
    wire [31:0] sum11_a, sum11_b, sum11_c;
    wire d_m1, d_m2, d_m3, d_m4, d_m5;
    wire d_s11a, d_s11b, d_s11c, d_s11d, d_m22, d_m23;

    // Etapa 1: 5 Multiplicaciones en paralelo
    fp_unit #(.OP(4'd4)) u_m23_mult (.clk(clk), .rst_n(rst_n), .start(start), .a(KM_23),     .b(cos_q3),      .done(d_m1), .result(t_km23_c3));
    fp_unit #(.OP(4'd4)) u_m22_mult (.clk(clk), .rst_n(rst_n), .start(start), .a(TWO_KM23),  .b(cos_q3),      .done(d_m2), .result(t_2_km23_c3));
    fp_unit #(.OP(4'd4)) u_m11_1    (.clk(clk), .rst_n(rst_n), .start(start), .a(KM_11_c2),  .b(cos_2q2),     .done(d_m3), .result(t_c2));
    fp_unit #(.OP(4'd4)) u_m11_2    (.clk(clk), .rst_n(rst_n), .start(start), .a(KM_11_c23), .b(cos_2q3_2q2), .done(d_m4), .result(t_c23));
    fp_unit #(.OP(4'd4)) u_m11_3    (.clk(clk), .rst_n(rst_n), .start(start), .a(KM_23),     .b(cos_q3_2q2),  .done(d_m5), .result(t_c3_2q2));

    wire all_mult_done = d_m1 & d_m2 & d_m3 & d_m4 & d_m5;

    // Etapa 2: Sumas de M23, M22 y primer nivel de M11
    fp_unit #(.OP(4'd5)) u_m23_add (.clk(clk), .rst_n(rst_n), .start(all_mult_done), .a(KM_33),   .b(t_km23_c3),   .done(d_m23),  .result(M23));
    fp_unit #(.OP(4'd5)) u_m22_add (.clk(clk), .rst_n(rst_n), .start(all_mult_done), .a(KM_22),   .b(t_2_km23_c3), .done(d_m22),  .result(M22));
    fp_unit #(.OP(4'd5)) u_s11_a   (.clk(clk), .rst_n(rst_n), .start(all_mult_done), .a(KM_11_0), .b(t_km23_c3),   .done(d_s11a), .result(sum11_a));
    fp_unit #(.OP(4'd5)) u_s11_b   (.clk(clk), .rst_n(rst_n), .start(all_mult_done), .a(t_c2),    .b(t_c23),       .done(d_s11b), .result(sum11_b));

    // Etapa 3 y 4: Árbol de reducción final para M11
    fp_unit #(.OP(4'd5)) u_s11_c (.clk(clk), .rst_n(rst_n), .start(d_s11a & d_s11b), .a(sum11_a), .b(sum11_b),  .done(d_s11c), .result(sum11_c));
    fp_unit #(.OP(4'd5)) u_s11_d (.clk(clk), .rst_n(rst_n), .start(d_s11c),          .a(sum11_c), .b(t_c3_2q2), .done(d_s11d), .result(M11));

    assign done = d_m23 & d_m22 & d_s11d;
endmodule