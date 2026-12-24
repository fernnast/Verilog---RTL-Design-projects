`timescale 1ns / 1ps

module tb_Ley_De_Control;

    // Reloj de 50 MHz (Periodo = 20 ns, igual al oscilador de la DE2i-150)
    reg clk;
    reg rst_n;

    // Entradas en formato IEEE-754 single (32 bits)
    reg [31:0] qd_1, qd_2, qd_3;
    reg [31:0] qpd_1, qpd_2, qpd_3;
    reg [31:0] qppd_1, qppd_2, qppd_3;
    reg [31:0] q_1, q_2, q_3;
    reg [31:0] qp_1, qp_2, qp_3;

    // Salidas del controlador
    wire [31:0] u1_out, u2_out, u3_out;
    wire        valid_out;

    // Instancia del Top-Level
    Ley_De_Control uut (
        .clk(clk),
        .rst_n(rst_n),
        .qd_1(qd_1),     .qd_2(qd_2),     .qd_3(qd_3),
        .qpd_1(qpd_1),   .qpd_2(qpd_2),   .qpd_3(qpd_3),
        .qppd_1(qppd_1), .qppd_2(qppd_2), .qppd_3(qppd_3),
        .q_1(q_1),       .q_2(q_2),       .q_3(q_3),
        .qp_1(qp_1),     .qp_2(qp_2),     .qp_3(qp_3),
        .u1_out(u1_out), .u2_out(u2_out), .u3_out(u3_out),
        .valid_out(valid_out)
    );

    // Generador de reloj 50 MHz
    initial clk = 0;
    always #10 clk = ~clk;

    // Contador de ciclos para medir latencia exacta
    integer cycle_count;
    reg     counting;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cycle_count <= 0;
            counting    <= 0;
        end else begin
            if (counting && !valid_out)
                cycle_count <= cycle_count + 1;
        end
    end

    initial begin
        // 1. Inicialización y Reset
        rst_n  = 0;
        qd_1   = 32'h0; qd_2   = 32'h0; qd_3   = 32'h0;
        qpd_1  = 32'h0; qpd_2  = 32'h0; qpd_3  = 32'h0;
        qppd_1 = 32'h0; qppd_2 = 32'h0; qppd_3 = 32'h0;
        q_1    = 32'h0; q_2    = 32'h0; q_3    = 32'h0;
        qp_1   = 32'h0; qp_2   = 32'h0; qp_3   = 32'h0;

        #100; // 5 ciclos en reset

        // 2. Cargar el punto de prueba exacto de MATLAB (IEEE-754 single)
        // q = [0.2, 0.4, -0.3]
        q_1 = 32'h3e4ccccd;  q_2 = 32'h3ecccccd;  q_3 = 32'hbe99999a;
        // qp = [0.1, -0.2, 0.15]
        qp_1 = 32'h3dcccccd; qp_2 = 32'hbe4ccccd; qp_3 = 32'h3e19999a;
        // qd = [0.5, 0.6, -0.1]
        qd_1 = 32'h3f000000; qd_2 = 32'h3f19999a; qd_3 = 32'hbdcccccd;
        // qpd = [0.2, 0.1, -0.1]
        qpd_1 = 32'h3e4ccccd; qpd_2 = 32'h3dcccccd; qpd_3 = 32'hbdcccccd;
        // qppd = [0.05, -0.05, 0.02]
        qppd_1 = 32'h3d4ccccd; qppd_2 = 32'hbd4ccccd; qppd_3 = 32'h3ca3d70a;

        // Liberar reset e iniciar conteo
        @(posedge clk);
        rst_n    <= 1;
        counting <= 1;

        // 3. Esperar a que la FPGA termine todo el cálculo (valid_out == 1)
        wait (valid_out == 1'b1);
        @(posedge clk);
        counting <= 0;

        // 4. Mostrar resultados y latencia determinista
        $display("=========================================================");
        $display("  RESULTADOS FPGA (VERILOG IEEE-754 SINGLE)");
        $display("=========================================================");
        $display("  Latencia total : %0d ciclos de reloj", cycle_count);
        $display("  Tiempo (@50MHz): %0d ns (%.3f us)", cycle_count * 20, (cycle_count * 20.0) / 1000.0);
        $display("---------------------------------------------------------");
        $display("  u1_out = %f  (Hex: %h)", $bitstoshortreal(u1_out), u1_out);
        $display("  u2_out = %f  (Hex: %h)", $bitstoshortreal(u2_out), u2_out);
        $display("  u3_out = %f  (Hex: %h)", $bitstoshortreal(u3_out), u3_out);
        $display("=========================================================");

        #100;
        $stop;
    end
endmodule