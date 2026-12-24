module Ley_De_Control (
    input  wire        clk,
    input  wire        rst_n,
    // Referencias deseadas (desde Simulink / Trayectoria)
    input  wire [31:0] qd_1, qd_2, qd_3,
    input  wire [31:0] qpd_1, qpd_2, qpd_3,
    input  wire [31:0] qppd_1, qppd_2, qppd_3,
    // Estados actuales del robot (desde CoppeliaSim)
    input  wire [31:0] q_1, q_2, q_3,
    input  wire [31:0] qp_1, qp_2, qp_3,
    // Salidas de torque y bandera de dato válido
    output reg  [31:0] u1_out,
    output reg  [31:0] u2_out,
    output reg  [31:0] u3_out,
    output reg         valid_out
);
    // Ganancias del controlador (IEEE-754 single)
    localparam [31:0] KP1 = 32'h41000000; // 8.0
    localparam [31:0] KP2 = 32'h41000000; // 8.0
    localparam [31:0] KP3 = 32'h40cccccd; // 6.4
    localparam [31:0] KD1 = 32'h40a00000; // 5.0
    localparam [31:0] KD2 = 32'h40a00000; // 5.0
    localparam [31:0] KD3 = 32'h40800000; // 4.0

    // -------------------------------------------------------------------------
    // 0. Detector de nueva muestra para disparar start_pulse automáticamente
    // -------------------------------------------------------------------------
    reg [31:0] q1_prev, q2_prev, q3_prev, qd1_prev, qd2_prev, qd3_prev;
    reg        start_pulse;
    reg        first_run;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            q1_prev <= 32'd0; q2_prev <= 32'd0; q3_prev <= 32'd0;
            qd1_prev <= 32'd0; qd2_prev <= 32'd0; qd3_prev <= 32'd0;
            start_pulse <= 1'b0;
            first_run   <= 1'b1;
        end else begin
            if (first_run || (q_1 != q1_prev) || (q_2 != q2_prev) || (q_3 != q3_prev) ||
                (qd_1 != qd1_prev) || (qd_2 != qd2_prev) || (qd_3 != qd3_prev)) begin
                start_pulse <= 1'b1;
                first_run   <= 1'b0;
                q1_prev <= q_1; q2_prev <= q_2; q3_prev <= q_3;
                qd1_prev <= qd_1; qd2_prev <= qd_2; qd3_prev <= qd_3;
            end else begin
                start_pulse <= 1'b0;
            end
        end
    end

    // -------------------------------------------------------------------------
    // 1. Cálculo de Errores (e = qd - q, ep = qpd - qp) y Aceleración Virtual v
    // -------------------------------------------------------------------------
    wire [31:0] e1, e2, e3, ep1, ep2, ep3;
    wire de1, de2, de3, dep1, dep2, dep3;

    fp_unit #(.OP(4'd6)) u_e1  (.clk(clk), .rst_n(rst_n), .start(start_pulse), .a(qd_1),  .b(q_1),  .done(de1),  .result(e1));
    fp_unit #(.OP(4'd6)) u_e2  (.clk(clk), .rst_n(rst_n), .start(start_pulse), .a(qd_2),  .b(q_2),  .done(de2),  .result(e2));
    fp_unit #(.OP(4'd6)) u_e3  (.clk(clk), .rst_n(rst_n), .start(start_pulse), .a(qd_3),  .b(q_3),  .done(de3),  .result(e3));
    fp_unit #(.OP(4'd6)) u_ep1 (.clk(clk), .rst_n(rst_n), .start(start_pulse), .a(qpd_1), .b(qp_1), .done(dep1), .result(ep1));
    fp_unit #(.OP(4'd6)) u_ep2 (.clk(clk), .rst_n(rst_n), .start(start_pulse), .a(qpd_2), .b(qp_2), .done(dep2), .result(ep2));
    fp_unit #(.OP(4'd6)) u_ep3 (.clk(clk), .rst_n(rst_n), .start(start_pulse), .a(qpd_3), .b(qp_3), .done(dep3), .result(ep3));

    // Kp*e y Kd*ep
    wire [31:0] kpe1, kpe2, kpe3, kdep1, kdep2, kdep3;
    wire dkpe1, dkpe2, dkpe3, dkdep1, dkdep2, dkdep3;

    fp_unit #(.OP(4'd4)) u_kpe1  (.clk(clk), .rst_n(rst_n), .start(de1),  .a(KP1), .b(e1),  .done(dkpe1),  .result(kpe1));
    fp_unit #(.OP(4'd4)) u_kpe2  (.clk(clk), .rst_n(rst_n), .start(de2),  .a(KP2), .b(e2),  .done(dkpe2),  .result(kpe2));
    fp_unit #(.OP(4'd4)) u_kpe3  (.clk(clk), .rst_n(rst_n), .start(de3),  .a(KP3), .b(e3),  .done(dkpe3),  .result(kpe3));
    fp_unit #(.OP(4'd4)) u_kdep1 (.clk(clk), .rst_n(rst_n), .start(dep1), .a(KD1), .b(ep1), .done(dkdep1), .result(kdep1));
    fp_unit #(.OP(4'd4)) u_kdep2 (.clk(clk), .rst_n(rst_n), .start(dep2), .a(KD2), .b(ep2), .done(dkdep2), .result(kdep2));
    fp_unit #(.OP(4'd4)) u_kdep3 (.clk(clk), .rst_n(rst_n), .start(dep3), .a(KD3), .b(ep3), .done(dkdep3), .result(kdep3));

    // pd_i = Kp*e_i + Kd*ep_i  ->  v_i = qppd_i + pd_i
    wire [31:0] pd1, pd2, pd3, v1, v2, v3;
    wire dpd1, dpd2, dpd3, dv1, dv2, dv3;

    fp_unit #(.OP(4'd5)) u_pd1 (.clk(clk), .rst_n(rst_n), .start(dkpe1 & dkdep1), .a(kpe1), .b(kdep1), .done(dpd1), .result(pd1));
    fp_unit #(.OP(4'd5)) u_pd2 (.clk(clk), .rst_n(rst_n), .start(dkpe2 & dkdep2), .a(kpe2), .b(kdep2), .done(dpd2), .result(pd2));
    fp_unit #(.OP(4'd5)) u_pd3 (.clk(clk), .rst_n(rst_n), .start(dkpe3 & dkdep3), .a(kpe3), .b(kdep3), .done(dpd3), .result(pd3));

    fp_unit #(.OP(4'd5)) u_v1  (.clk(clk), .rst_n(rst_n), .start(dpd1), .a(qppd_1), .b(pd1), .done(dv1), .result(v1));
    fp_unit #(.OP(4'd5)) u_v2  (.clk(clk), .rst_n(rst_n), .start(dpd2), .a(qppd_2), .b(pd2), .done(dv2), .result(v2));
    fp_unit #(.OP(4'd5)) u_v3  (.clk(clk), .rst_n(rst_n), .start(dpd3), .a(qppd_3), .b(pd3), .done(dv3), .result(v3));

    // -------------------------------------------------------------------------
    // 2. Unidad Trigonométrica + Matrices Dinámicas M, C y G en Paralelo
    // -------------------------------------------------------------------------
    wire [31:0] sin_q2, cos_q2, sin_q3, cos_q3, cos_q2_q3;
    wire [31:0] sin_2q2, cos_2q2, sin_q3_2q2, cos_q3_2q2, sin_2q3_2q2, cos_2q3_2q2;
    wire        done_trig;

    Trig_Unit u_trig (
        .clk(clk), .rst_n(rst_n), .start(start_pulse),
        .q2(q_2), .q3(q_3), .done(done_trig),
        .sin_q2(sin_q2), .cos_q2(cos_q2),
        .sin_q3(sin_q3), .cos_q3(cos_q3),
        .cos_q2_q3(cos_q2_q3),
        .sin_2q2(sin_2q2), .cos_2q2(cos_2q2),
        .sin_q3_2q2(sin_q3_2q2), .cos_q3_2q2(cos_q3_2q2),
        .sin_2q3_2q2(sin_2q3_2q2), .cos_2q3_2q2(cos_2q3_2q2)
    );

    wire [31:0] G1, G2, G3;
    wire [31:0] M11, M12, M13, M21, M22, M23, M31, M32, M33;
    wire [31:0] C11, C12, C13, C21, C22, C23, C31, C32, C33;
    wire        done_G, done_M, done_C;

    Vector_G u_G (
        .clk(clk), .rst_n(rst_n), .start(done_trig),
        .cos_q2(cos_q2), .cos_q2_q3(cos_q2_q3),
        .done(done_G), .G1(G1), .G2(G2), .G3(G3)
    );

    Matriz_M u_M (
        .clk(clk), .rst_n(rst_n), .start(done_trig),
        .cos_q3(cos_q3), .cos_2q2(cos_2q2),
        .cos_q3_2q2(cos_q3_2q2), .cos_2q3_2q2(cos_2q3_2q2),
        .done(done_M),
        .M11(M11), .M12(M12), .M13(M13),
        .M21(M21), .M22(M22), .M23(M23),
        .M31(M31), .M32(M32), .M33(M33)
    );

    Matriz_C u_C (
        .clk(clk), .rst_n(rst_n), .start(done_trig),
        .qp1(qp_1), .qp2(qp_2), .qp3(qp_3),
        .sin_q3(sin_q3), .sin_2q2(sin_2q2),
        .sin_q3_2q2(sin_q3_2q2), .sin_2q3_2q2(sin_2q3_2q2),
        .done(done_C),
        .C11(C11), .C12(C12), .C13(C13),
        .C21(C21), .C22(C22), .C23(C23),
        .C31(C31), .C32(C32), .C33(C33)
    );

    // -------------------------------------------------------------------------
    // 3. Ley de Control: u = M*v + C*qp + G (aprovechando ceros de M y C)
    // -------------------------------------------------------------------------
    wire start_law = done_M & done_C & done_G & dv1 & dv2 & dv3;

    // --- Articulación 1: u1 = M11*v1 + (C11*qp1 + C12*qp2 + C13*qp3) + 0 ---
    wire [31:0] m11_v1, c11_qp1, c12_qp2, c13_qp3, c1_ab, c1_tot, u1_calc;
    wire dm11, dc11, dc12, dc13, dc1ab, dc1tot, du1;

    fp_unit #(.OP(4'd4)) u_m11v1  (.clk(clk), .rst_n(rst_n), .start(start_law),     .a(M11),     .b(v1),      .done(dm11),   .result(m11_v1));
    fp_unit #(.OP(4'd4)) u_c11qp1 (.clk(clk), .rst_n(rst_n), .start(start_law),     .a(C11),     .b(qp_1),    .done(dc11),   .result(c11_qp1));
    fp_unit #(.OP(4'd4)) u_c12qp2 (.clk(clk), .rst_n(rst_n), .start(start_law),     .a(C12),     .b(qp_2),    .done(dc12),   .result(c12_qp2));
    fp_unit #(.OP(4'd4)) u_c13qp3 (.clk(clk), .rst_n(rst_n), .start(start_law),     .a(C13),     .b(qp_3),    .done(dc13),   .result(c13_qp3));
    fp_unit #(.OP(4'd5)) u_c1ab   (.clk(clk), .rst_n(rst_n), .start(dc11 & dc12),   .a(c11_qp1), .b(c12_qp2), .done(dc1ab),  .result(c1_ab));
    fp_unit #(.OP(4'd5)) u_c1tot  (.clk(clk), .rst_n(rst_n), .start(dc1ab & dc13),  .a(c1_ab),   .b(c13_qp3), .done(dc1tot), .result(c1_tot));
    fp_unit #(.OP(4'd5)) u_u1     (.clk(clk), .rst_n(rst_n), .start(dm11 & dc1tot), .a(m11_v1),  .b(c1_tot),  .done(du1),    .result(u1_calc));

    // --- Articulación 2: u2 = (M22*v2 + M23*v3) + (C21*qp1 + C22*qp2 + C23*qp3) + G2 ---
    wire [31:0] m22_v2, m23_v3, m2_tot, c21_qp1, c22_qp2, c23_qp3, c2_ab, c2_tot, mc2, u2_calc;
    wire dm22, dm23, dm2tot, dc21, dc22, dc23, dc2ab, dc2tot, dmc2, du2;

    fp_unit #(.OP(4'd4)) u_m22v2  (.clk(clk), .rst_n(rst_n), .start(start_law),      .a(M22),     .b(v2),      .done(dm22),   .result(m22_v2));
    fp_unit #(.OP(4'd4)) u_m23v3  (.clk(clk), .rst_n(rst_n), .start(start_law),      .a(M23),     .b(v3),      .done(dm23),   .result(m23_v3));
    fp_unit #(.OP(4'd5)) u_m2tot  (.clk(clk), .rst_n(rst_n), .start(dm22 & dm23),    .a(m22_v2),  .b(m23_v3),  .done(dm2tot), .result(m2_tot));
    fp_unit #(.OP(4'd4)) u_c21qp1 (.clk(clk), .rst_n(rst_n), .start(start_law),      .a(C21),     .b(qp_1),    .done(dc21),   .result(c21_qp1));
    fp_unit #(.OP(4'd4)) u_c22qp2 (.clk(clk), .rst_n(rst_n), .start(start_law),      .a(C22),     .b(qp_2),    .done(dc22),   .result(c22_qp2));
    fp_unit #(.OP(4'd4)) u_c23qp3 (.clk(clk), .rst_n(rst_n), .start(start_law),      .a(C23),     .b(qp_3),    .done(dc23),   .result(c23_qp3));
    fp_unit #(.OP(4'd5)) u_c2ab   (.clk(clk), .rst_n(rst_n), .start(dc21 & dc22),    .a(c21_qp1), .b(c22_qp2), .done(dc2ab),  .result(c2_ab));
    fp_unit #(.OP(4'd5)) u_c2tot  (.clk(clk), .rst_n(rst_n), .start(dc2ab & dc23),   .a(c2_ab),   .b(c23_qp3), .done(dc2tot), .result(c2_tot));
    fp_unit #(.OP(4'd5)) u_mc2    (.clk(clk), .rst_n(rst_n), .start(dm2tot & dc2tot),.a(m2_tot),  .b(c2_tot),  .done(dmc2),   .result(mc2));
    fp_unit #(.OP(4'd5)) u_u2     (.clk(clk), .rst_n(rst_n), .start(dmc2),           .a(mc2),     .b(G2),      .done(du2),    .result(u2_calc));

    // --- Articulación 3: u3 = (M32*v2 + M33*v3) + (C31*qp1 + C32*qp2) + G3 ---
    wire [31:0] m32_v2, m33_v3, m3_tot, c31_qp1, c32_qp2, c3_tot, mc3, u3_calc;
    wire dm32, dm33, dm3tot, dc31, dc32, dc3tot, dmc3, du3;

    fp_unit #(.OP(4'd4)) u_m32v2  (.clk(clk), .rst_n(rst_n), .start(start_law),      .a(M32),     .b(v2),      .done(dm32),   .result(m32_v2));
    fp_unit #(.OP(4'd4)) u_m33v3  (.clk(clk), .rst_n(rst_n), .start(start_law),      .a(M33),     .b(v3),      .done(dm33),   .result(m33_v3));
    fp_unit #(.OP(4'd5)) u_m3tot  (.clk(clk), .rst_n(rst_n), .start(dm32 & dm33),    .a(m32_v2),  .b(m33_v3),  .done(dm3tot), .result(m3_tot));
    fp_unit #(.OP(4'd4)) u_c31qp1 (.clk(clk), .rst_n(rst_n), .start(start_law),      .a(C31),     .b(qp_1),    .done(dc31),   .result(c31_qp1));
    fp_unit #(.OP(4'd4)) u_c32qp2 (.clk(clk), .rst_n(rst_n), .start(start_law),      .a(C32),     .b(qp_2),    .done(dc32),   .result(c32_qp2));
    fp_unit #(.OP(4'd5)) u_c3tot  (.clk(clk), .rst_n(rst_n), .start(dc31 & dc32),    .a(c31_qp1), .b(c32_qp2), .done(dc3tot), .result(c3_tot));
    fp_unit #(.OP(4'd5)) u_mc3    (.clk(clk), .rst_n(rst_n), .start(dm3tot & dc3tot),.a(m3_tot),  .b(c3_tot),  .done(dmc3),   .result(mc3));
    fp_unit #(.OP(4'd5)) u_u3     (.clk(clk), .rst_n(rst_n), .start(dmc3),           .a(mc3),     .b(G3),      .done(du3),    .result(u3_calc));

    // -------------------------------------------------------------------------
    // 4. Registro de salida síncrono (captura solo cuando all_done == 1)
    // -------------------------------------------------------------------------
    wire all_done = du1 & du2 & du3;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            u1_out    <= 32'h00000000;
            u2_out    <= 32'h00000000;
            u3_out    <= 32'h00000000;
            valid_out <= 1'b0;
        end else if (all_done) begin
            u1_out    <= u1_calc;
            u2_out    <= u2_calc;
            u3_out    <= u3_calc;
            valid_out <= 1'b1;
        end else if (start_pulse) begin
            valid_out <= 1'b0;
        end
    end
endmodule