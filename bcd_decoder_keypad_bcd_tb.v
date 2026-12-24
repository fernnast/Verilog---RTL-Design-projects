`timescale 1ns / 1ps
module dec_teclado_tb;
    reg  [3:0] filas;
    reg  [2:0] columnas;
    wire [3:0] bcd;
    dec_teclado uut (
        .filas(filas),
        .columnas(columnas),
        .bcd(bcd)
    );
    initial begin
        $monitor("Tiempo = %0t ns | Filas = %b | Columnas = %b | Salida BCD = %b", 
                 $time, filas, columnas, bcd);
        filas = 4'b0000; columnas = 3'b000; #10; 
        filas = 4'b0001; columnas = 3'b001; #10; 
        filas = 4'b0001; columnas = 3'b010; #10; 
        filas = 4'b0010; columnas = 3'b010; #10; 
        filas = 4'b0100; columnas = 3'b100; #10; 
        filas = 4'b1000; columnas = 3'b001; #10; 
        filas = 4'b1000; columnas = 3'b010; #10; 
        filas = 4'b1000; columnas = 3'b100; #10; 
        filas = 4'b0000; columnas = 3'b000; #10; 
        $stop;
    end
endmodule