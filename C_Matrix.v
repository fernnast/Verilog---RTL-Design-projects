module Matriz_C (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] qp1, qp2, qp3,
    input  wire [31:0] sin_q3,
    input  wire [31:0] sin_2q2,
    input  wire [31:0] sin_q3_2q2,
    input  wire [31:0] sin_2q3_2q2,
    output wire        done,
    output wire [31:0] C11, C12, C13,
    output wire [31:0] C21, C22, C23,
    output wire [31:0] C31, C32, C33
);
    localparam [31:0] KC_1      = 32'h3b23d70a; // 0.0025
    localparam [31:0] TWO_A2    = 32'h3f000000; // 0.50
    localparam [31:0] A3_VAL    = 32'h3e4ccccd; // 0.20
    localparam [31:0] KM_23     = 32'h3b23d70a; // 0.0025
    localparam [31:0] KM_11_c2  = 32'h3b99999a; // 0.0046875
    localparam [31:0] KM_11_c23 = 32'h3a03126f; // 0.0005

    assign C33 = 32'h00000000;

    // Etapa 1: Productos trigonométricos y suma (qp2 + qp3) en paralelo
    wire [31:0] m_s3, m_s3_2q2, m_s23_2q2, p_t21_a, p_t21_b, p_t21_c, km23_s3, qp2_plus_qp3;
    wire d1, d2, d3, d4, d5, d6, d7, d8;

    fp_unit #(.OP(4'd4)) u_c1      (.clk(clk), .rst_n(rst_n), .start(start), .a(TWO_A2),    .b(sin_q3),      .done(d1), .result(m_s3));
    fp_unit #(.OP(4'd4)) u_c2      (.clk(clk), .rst_n(rst_n), .start(start), .a(TWO_A2),    .b(sin_q3_2q2),  .done(d2), .result(m_s3_2q2));
    fp_unit #(.OP(4'd4)) u_c3      (.clk(clk), .rst_n(rst_n), .start(start), .a(A3_VAL),    .b(sin_2q3_2q2), .done(d3), .result(m_s23_2q2));
    fp_unit #(.OP(4'd4)) u_c7      (.clk(clk), .rst_n(rst_n), .start(start), .a(KM_11_c2),  .b(sin_2q2),     .done(d4), .result(p_t21_a));
    fp_unit #(.OP(4'd4)) u_c8      (.clk(clk), .rst_n(rst_n), .start(start), .a(KM_23),     .b(sin_q3_2q2),  .done(d5), .result(p_t21_b));
    fp_unit #(.OP(4'd4)) u_c9      (.clk(clk), .rst_n(rst_n), .start(start), .a(KM_11_c23), .b(sin_2q3_2q2), .done(d6), .result(p_t21_c));
    fp_unit #(.OP(4'd4)) u_km23_s3 (.clk(clk), .rst_n(rst_n), .start(start), .a(KM_23),     .b(sin_q3),      .done(d7), .result(km23_s3));
    fp_unit #(.OP(4'd5)) u_qp23    (.clk(clk), .rst_n(rst_n), .start(start), .a(qp2),       .b(qp3),         .done(d8), .result(qp2_plus_qp3));

    wire s1_done = d1 & d2 & d3 & d4 & d5 & d6 & d7 & d8;

    // Etapa 2: Sumas intermedias y productos inferiores (C32, C22, C23)
    wire [31:0] sum_t19_a, s_t21_ab, c22_pos, c23_pos;
    wire ds1, ds2, dc32, dc22, dc23;

    fp_unit #(.OP(4'd5)) u_c4   (.clk(clk), .rst_n(rst_n), .start(s1_done), .a(m_s3),    .b(m_s3_2q2),     .done(ds1),  .result(sum_t19_a));
    fp_unit #(.OP(4'd5)) u_c10  (.clk(clk), .rst_n(rst_n), .start(s1_done), .a(p_t21_a), .b(p_t21_b),      .done(ds2),  .result(s_t21_ab));
    fp_unit #(.OP(4'd4)) u_c32  (.clk(clk), .rst_n(rst_n), .start(s1_done), .a(km23_s3), .b(qp2),          .done(dc32), .result(C32));
    fp_unit #(.OP(4'd4)) u_c22  (.clk(clk), .rst_n(rst_n), .start(s1_done), .a(km23_s3), .b(qp3),          .done(dc22), .result(c22_pos));
    fp_unit #(.OP(4'd4)) u_c23  (.clk(clk), .rst_n(rst_n), .start(s1_done), .a(km23_s3), .b(qp2_plus_qp3), .done(dc23), .result(c23_pos));

    assign C22 = {~c22_pos[31], c22_pos[30:0]};
    assign C23 = {~c23_pos[31], c23_pos[30:0]};

    // Etapa 3: Sumas finales de t19 y t21
    wire [31:0] t19, t21;
    wire dt19, dt21;

    fp_unit #(.OP(4'd5)) u_c5  (.clk(clk), .rst_n(rst_n), .start(ds1), .a(sum_t19_a), .b(m_s23_2q2), .done(dt19), .result(t19));
    fp_unit #(.OP(4'd5)) u_c11 (.clk(clk), .rst_n(rst_n), .start(ds2), .a(s_t21_ab),  .b(p_t21_c),   .done(dt21), .result(t21));

    // Etapa 4: Multiplicación por KC_1 y productos con velocidades (C21, C12, C11 parte a)
    wire [31:0] kc1_t19, p_c11_a;
    wire dkc1, dc21, dc11a;

    fp_unit #(.OP(4'd4)) u_c6    (.clk(clk), .rst_n(rst_n), .start(dt19), .a(KC_1), .b(t19), .done(dkc1),  .result(kc1_t19));
    fp_unit #(.OP(4'd4)) u_c21   (.clk(clk), .rst_n(rst_n), .start(dt21), .a(t21),  .b(qp1), .done(dc21),  .result(C21));
    fp_unit #(.OP(4'd4)) u_c11_1 (.clk(clk), .rst_n(rst_n), .start(dt21), .a(qp2),  .b(t21), .done(dc11a), .result(p_c11_a));

    assign C12 = {~C21[31], C21[30:0]};

    // Etapa 5: Productos finales C31, C13 y C11 parte b
    wire [31:0] p_c11_b;
    wire dc31, dc11b;

    fp_unit #(.OP(4'd4)) u_c31   (.clk(clk), .rst_n(rst_n), .start(dkc1), .a(kc1_t19), .b(qp1), .done(dc31),  .result(C31));
    fp_unit #(.OP(4'd4)) u_c11_2 (.clk(clk), .rst_n(rst_n), .start(dkc1), .a(qp3),     .b(kc1_t19), .done(dc11b), .result(p_c11_b));

    assign C13 = {~C31[31], C31[30:0]};

    // Etapa 6: Suma final de C11
    wire [31:0] sum_c11;
    wire dc11;

    fp_unit #(.OP(4'd5)) u_c11_3 (.clk(clk), .rst_n(rst_n), .start(dc11a & dc11b), .a(p_c11_a), .b(p_c11_b), .done(dc11), .result(sum_c11));
    assign C11 = {~sum_c11[31], sum_c11[30:0]};

    assign done = dc32 & dc22 & dc23 & dc21 & dc31 & dc11;
endmodule