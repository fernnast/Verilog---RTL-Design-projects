module Trig_Unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] q2,
    input  wire [31:0] q3,
    output wire        done,
    output wire [31:0] sin_q2, cos_q2,
    output wire [31:0] sin_q3, cos_q3,
    output wire [31:0] cos_q2_q3,
    output wire [31:0] sin_2q2, cos_2q2,
    output wire [31:0] sin_q3_2q2, cos_q3_2q2,
    output wire [31:0] sin_2q3_2q2, cos_2q3_2q2
);
    // Multiplicación exacta por 2 en IEEE-754: sumar 1 al exponente (si != 0)
    wire [31:0] two_q2 = (q2[30:23] == 8'd0) ? 32'd0 : {q2[31], q2[30:23] + 8'd1, q2[22:0]};
    wire [31:0] two_q3 = (q3[30:23] == 8'd0) ? 32'd0 : {q3[31], q3[30:23] + 8'd1, q3[22:0]};

    // Ángulos compuestos: ang_a = q3 + 2*q2 , ang_b = 2*q3 + 2*q2
    wire [31:0] ang_a, ang_b;
    wire d_anga, d_angb;

    fp_unit #(.OP(4'd5)) u_anga (.clk(clk), .rst_n(rst_n), .start(start), .a(q3),     .b(two_q2), .done(d_anga), .result(ang_a));
    fp_unit #(.OP(4'd5)) u_angb (.clk(clk), .rst_n(rst_n), .start(start), .a(two_q3), .b(two_q2), .done(d_angb), .result(ang_b));

    // Evaluación trigonométrica en paralelo
    wire d_sc1, d_sc2, d_sc3, d_sc4, d_sc5;

    SinCos_FP32 sc_q2      (.clk(clk), .rst_n(rst_n), .start(start),  .theta(q2),     .done(d_sc1), .sin_out(sin_q2),      .cos_out(cos_q2));
    SinCos_FP32 sc_q3      (.clk(clk), .rst_n(rst_n), .start(start),  .theta(q3),     .done(d_sc2), .sin_out(sin_q3),      .cos_out(cos_q3));
    SinCos_FP32 sc_2q2     (.clk(clk), .rst_n(rst_n), .start(start),  .theta(two_q2), .done(d_sc3), .sin_out(sin_2q2),     .cos_out(cos_2q2));
    SinCos_FP32 sc_q3_2q2  (.clk(clk), .rst_n(rst_n), .start(d_anga), .theta(ang_a),  .done(d_sc4), .sin_out(sin_q3_2q2),  .cos_out(cos_q3_2q2));
    SinCos_FP32 sc_2q3_2q2 (.clk(clk), .rst_n(rst_n), .start(d_angb), .theta(ang_b),  .done(d_sc5), .sin_out(sin_2q3_2q2), .cos_out(cos_2q3_2q2));

    // cos(q2 + q3) = cos(q2)*cos(q3) - sin(q2)*sin(q3)
    wire [31:0] cc, ss;
    wire d_cc, d_ss, d_c23;
    fp_unit #(.OP(4'd4)) u_cc  (.clk(clk), .rst_n(rst_n), .start(d_sc1 & d_sc2), .a(cos_q2), .b(cos_q3), .done(d_cc),  .result(cc));
    fp_unit #(.OP(4'd4)) u_ss  (.clk(clk), .rst_n(rst_n), .start(d_sc1 & d_sc2), .a(sin_q2), .b(sin_q3), .done(d_ss),  .result(ss));
    fp_unit #(.OP(4'd6)) u_c23 (.clk(clk), .rst_n(rst_n), .start(d_cc & d_ss),   .a(cc),     .b(ss),     .done(d_c23), .result(cos_q2_q3));

    assign done = d_sc3 & d_sc4 & d_sc5 & d_c23;
endmodule