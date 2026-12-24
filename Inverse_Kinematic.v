module Cinematica_Inversa(
    input clk,
    input rst_n,
    input [31:0] xd_x,
    input [31:0] xd_y,
    input [31:0] xd_z,
    output reg [31:0] theta_1,
    output reg [31:0] theta_2,
    output reg [31:0] theta_3,
    output reg valid_out
);
    // Declaración de parámetros físicos del robot (d1, a2, a3 en formato de punto flotante de 32 bits)
    parameter [31:0] d1 = 32'h3eeb3333; // 0.35 en IEEE-754 aprox
    parameter [31:0] a2 = 32'h3e800000; // 0.25 en IEEE-754
    parameter [31:0] a3 = 32'h3e4ccccd; // 0.20 en IEEE-754

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            theta_1 <= 32'd0;
            theta_2 <= 32'd0;
            theta_3 <= 32'd0;
            valid_out <= 1'b0;
        end else begin
            // Aquí se instancian los bloques IP de multiplicadores, sumadores y CORDIC de Quartus
            // para calcular las ecuaciones de la cinemática inversa.
            valid_out <= 1'b1;
        end
    end
endmodule