`timescale 1ns/1ps

module Practica4_tb;

reg clk;
reg rst;
reg inicio;
wire tx;
wire envio;
wire fin;
wire gpio;

Practica4 #(.DIV(4), .LEN(4)) uut (
.clk(clk),
.rst(rst),
.inicio(inicio),
.tx(tx),
.envio(envio),
.fin(fin),
.gpio(gpio)
);

always #10 clk = ~clk;

initial begin
clk = 0;
rst = 1;
inicio = 0;

#50 rst = 0;
#40 inicio = 1;
#40 inicio = 0;

wait(fin == 1);
#100 $stop;
end

endmodule