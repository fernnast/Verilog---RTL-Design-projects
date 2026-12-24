`timescale 1ns / 1ps
module dec_teclado (
    input  wire [3:0] filas,    
    input  wire [2:0] columnas, 
    output reg  [3:0] bcd       
);
    always @(*) begin
        case ({filas, columnas})
            7'b0001_001: bcd = 4'b0001; 
            7'b0001_010: bcd = 4'b0010; 
            7'b0001_100: bcd = 4'b0011;
            7'b0010_001: bcd = 4'b0100; 
            7'b0010_010: bcd = 4'b0101; 
            7'b0010_100: bcd = 4'b0110; 
            7'b0100_001: bcd = 4'b0111; 
            7'b0100_010: bcd = 4'b1000; 
            7'b0100_100: bcd = 4'b1001; 
            7'b1000_001: bcd = 4'b1010; 
            7'b1000_010: bcd = 4'b0000; 
            7'b1000_100: bcd = 4'b1011;  
            default:     bcd = 4'b1111; 
        endcase
    end
endmodule