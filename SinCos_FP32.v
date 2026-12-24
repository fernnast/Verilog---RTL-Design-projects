module SinCos_FP32 (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] theta,      // Ángulo en radianes (IEEE-754 single)
    output wire        done,
    output wire [31:0] sin_out,
    output wire [31:0] cos_out
);
    // Coeficientes Minimax IEEE-754 single en [0, pi/2]
    localparam [31:0] ONE      = 32'h3f800000; //  1.0
    localparam [31:0] S_C1     = 32'hbe2aaaab; // -0.16666667 (-1/6)
    localparam [31:0] S_C2     = 32'h3c088889; //  0.00833333 ( 1/120)
    localparam [31:0] C_C1     = 32'hbf000000; // -0.50000000 (-1/2)
    localparam [31:0] C_C2     = 32'h3d2aaaab; //  0.04166667 ( 1/24)
    localparam [31:0] INV_PI2  = 32'h3f22f983; //  2/pi = 0.63661977
    localparam [31:0] PI_2     = 32'h3fc90fdb; //  pi/2 = 1.57079633

    // Nota: Para trayectorias articulares típicas dentro de [-pi/2, pi/2],
    // x = |theta|, signo_sin = theta[31], signo_cos = 0.
    // Si tus articulaciones superan +-90 grados (+-1.5708 rad), incluimos
    // reducción completa por cuadrante:
    wire        sign_in = theta[31];
    wire [31:0] abs_th  = {1'b0, theta[30:0]};

    // Multiplicación por 2/pi para detectar cuadrante
    wire [31:0] q_float;
    wire        d_q;
    fp_unit #(.OP(4'd4)) u_scale (
        .clk(clk), .rst_n(rst_n), .start(start),
        .a(abs_th), .b(INV_PI2), .done(d_q), .result(q_float)
    );

    // Extracción de parte entera del cuadrante (0, 1, 2, 3) desde IEEE-754
    wire [7:0] exp_q  = q_float[30:23];
    wire [23:0] man_q = {1'b1, q_float[22:0]};
    wire [1:0] quad   = (exp_q < 8'd127) ? 2'd0 :
                        (exp_q == 8'd127) ? 2'd1 :
                        (exp_q == 8'd128) ? man_q[23:22] : 2'd0;

    // Ángulo reducido x = |theta| - quad * (pi/2)
    wire [31:0] quad_pi2 = (quad == 2'd0) ? 32'h00000000 :
                           (quad == 2'd1) ? PI_2 :
                           (quad == 2'd2) ? 32'h40490fdb : // pi
                                            32'h4096cbe4;  // 3*pi/2

    wire [31:0] x_red;
    wire        d_sub;
    fp_unit #(.OP(4'd6)) u_red (
        .clk(clk), .rst_n(rst_n), .start(d_q),
        .a(abs_th), .b(quad_pi2), .done(d_sub), .result(x_red)
    );

    // Cálculo de x^2
    wire [31:0] x2;
    wire        d_x2;
    fp_unit #(.OP(4'd4)) u_x2 (
        .clk(clk), .rst_n(rst_n), .start(d_sub),
        .a(x_red), .b(x_red), .done(d_x2), .result(x2)
    );

    // Evaluación en paralelo de polinomios de Seno y Coseno en [0, pi/2]
    wire [31:0] s_t1, s_t2, s_t3, s_poly;
    wire [31:0] c_t1, c_t2, c_poly;
    wire ds1, ds2, ds3, ds4, dc1, dc2, dc3;

    // Rama Seno: x * (1 + x^2 * (-1/6 + x^2 * 1/120))
    fp_unit #(.OP(4'd4)) us1 (.clk(clk), .rst_n(rst_n), .start(d_x2), .a(S_C2), .b(x2),   .done(ds1), .result(s_t1));
    fp_unit #(.OP(4'd5)) us2 (.clk(clk), .rst_n(rst_n), .start(ds1),  .a(S_C1), .b(s_t1), .done(ds2), .result(s_t2));
    fp_unit #(.OP(4'd4)) us3 (.clk(clk), .rst_n(rst_n), .start(ds2),  .a(x2),   .b(s_t2), .done(ds3), .result(s_t3));
    fp_unit #(.OP(4'd5)) us4 (.clk(clk), .rst_n(rst_n), .start(ds3),  .a(ONE),  .b(s_t3), .done(ds4), .result(s_poly));

    wire [31:0] sin_base;
    wire d_sin_f;
    fp_unit #(.OP(4'd4)) us5 (.clk(clk), .rst_n(rst_n), .start(ds4),  .a(x_red), .b(s_poly), .done(d_sin_f), .result(sin_base));

    // Rama Coseno: 1 + x^2 * (-1/2 + x^2 * 1/24)
    fp_unit #(.OP(4'd4)) uc1 (.clk(clk), .rst_n(rst_n), .start(d_x2), .a(C_C2), .b(x2),   .done(dc1), .result(c_t1));
    fp_unit #(.OP(4'd5)) uc2 (.clk(clk), .rst_n(rst_n), .start(dc1),  .a(C_C1), .b(c_t1), .done(dc2), .result(c_t2));
    fp_unit #(.OP(4'd4)) uc3 (.clk(clk), .rst_n(rst_n), .start(dc2),  .a(x2),   .b(c_t2), .done(dc3), .result(c_poly));

    wire [31:0] cos_base;
    wire d_cos_f;
    fp_unit #(.OP(4'd5)) uc4 (.clk(clk), .rst_n(rst_n), .start(dc3),  .a(ONE),  .b(c_poly), .done(d_cos_f), .result(cos_base));

    // Reconstrucción de cuadrante y signo original (combinacional, 0 ciclos)
    wire [31:0] sin_q = (quad == 2'd0) ? sin_base :
                        (quad == 2'd1) ? cos_base :
                        (quad == 2'd2) ? {~sin_base[31], sin_base[30:0]} :
                                         {~cos_base[31], cos_base[30:0]};

    wire [31:0] cos_q = (quad == 2'd0) ? cos_base :
                        (quad == 2'd1) ? {~sin_base[31], sin_base[30:0]} :
                        (quad == 2'd2) ? {~cos_base[31], cos_base[30:0]} :
                                         sin_base;

    // Aplicar paridad: sin(-th) = -sin(th), cos(-th) = cos(th)
    assign sin_out = {sin_q[31] ^ sign_in, sin_q[30:0]};
    assign cos_out = cos_q;
    assign done    = d_sin_f & d_cos_f;
endmodule