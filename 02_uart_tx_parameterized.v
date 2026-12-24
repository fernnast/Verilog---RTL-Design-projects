module Practica4 (
input clk,
input rst,
input inicio,
output reg tx,
output reg envio,
output reg fin,
output gpio
);

parameter DIV = 5208;
parameter LEN = 111;

reg [12:0] cnt_baud;
reg [3:0] cnt_bit;
reg [6:0] idx;
reg [9:0] trama;
reg [1:0] edo;
reg [7:0] msg [0:LEN-1];

assign gpio = tx;

initial begin
msg[0]   = "E"; msg[1]   = "q"; msg[2]   = "u"; msg[3]   = "i";
msg[4]   = "p"; msg[5]   = "o"; msg[6]   = "6"; msg[7]   = ",";
msg[8]   = " "; msg[9]   = "A"; msg[10]  = "l"; msg[11]  = "a";
msg[12]  = "n"; msg[13]  = " "; msg[14]  = "A"; msg[15]  = "l";
msg[16]  = "e"; msg[17]  = "j"; msg[18]  = "a"; msg[19]  = "n";
msg[20]  = "d"; msg[21]  = "r"; msg[22]  = "o"; msg[23]  = " ";
msg[24]  = "P"; msg[25]  = "e"; msg[26]  = "r"; msg[27]  = "e";
msg[28]  = "z"; msg[29]  = " "; msg[30]  = "L"; msg[31]  = "o";
msg[32]  = "p"; msg[33]  = "e"; msg[34]  = "z"; msg[35]  = " ";
msg[36]  = "L"; msg[37]  = "u"; msg[38]  = "i"; msg[39]  = "s";
msg[40]  = " "; msg[41]  = "F"; msg[42]  = "e"; msg[43]  = "r";
msg[44]  = "n"; msg[45]  = "a"; msg[46]  = "n"; msg[47]  = "d";
msg[48]  = "o"; msg[49]  = " "; msg[50]  = "D"; msg[51]  = "e";
msg[52]  = "y"; msg[53]  = "r"; msg[54]  = "a"; msg[55]  = " ";
msg[56]  = "C"; msg[57]  = "a"; msg[58]  = "s"; msg[59]  = "t";
msg[60]  = "e"; msg[61]  = "l"; msg[62]  = "l"; msg[63]  = "a";
msg[64]  = "n"; msg[65]  = "o"; msg[66]  = "s"; msg[67]  = ",";
msg[68]  = " "; msg[69]  = "S"; msg[70]  = "i"; msg[71]  = "s";
msg[72]  = "t"; msg[73]  = "e"; msg[74]  = "m"; msg[75]  = "a";
msg[76]  = "s"; msg[77]  = " "; msg[78]  = "r"; msg[79]  = "e";
msg[80]  = "c"; msg[81]  = "o"; msg[82]  = "n"; msg[83]  = "f";
msg[84]  = "i"; msg[85]  = "g"; msg[86]  = "u"; msg[87]  = "r";
msg[88]  = "a"; msg[89]  = "b"; msg[90]  = "l"; msg[91]  = "e";
msg[92]  = "s"; msg[93]  = ","; msg[94]  = " "; msg[95]  = "C";
msg[96]  = "a"; msg[97]  = "l"; msg[98]  = "e"; msg[99]  = "n";
msg[100] = "d"; msg[101] = "a"; msg[102] = "r"; msg[103] = "i";
msg[104] = "o"; msg[105] = " "; msg[106] = "2"; msg[107] = "6";
msg[108] = "B"; msg[109] = 8'h0D; msg[110] = 8'h0A;
end

always @(posedge clk or posedge rst) begin
if (rst) begin

edo <= 0;
tx <= 1'b1;
envio <= 1'b0;
fin <= 1'b0;
cnt_baud <= 0;
cnt_bit <= 0;
idx <= 0;

end else begin

case (edo)

0: begin
tx <= 1'b1;
envio <= 1'b0;

if (inicio) begin
fin <= 1'b0;
idx <= 0;
edo <= 1;

end
end

1: begin

trama <= {1'b1, msg[idx], 1'b0};
cnt_baud <= 0;
cnt_bit <= 0;
envio <= 1'b1;
edo <= 2;
end

2: begin

tx <= trama[cnt_bit];

if (cnt_baud < DIV - 1) begin
cnt_baud <= cnt_baud + 1;

end else begin

cnt_baud <= 0;

if (cnt_bit < 9) begin

cnt_bit <= cnt_bit + 1;

end else begin
edo <= 3;

end
end
end

3: begin

if (idx < LEN - 1) begin

idx <= idx + 1;
edo <= 1;

end else begin

envio <= 1'b0;
fin <= 1'b1;
tx <= 1'b1;

if (!inicio) edo <= 0;

end
end
endcase
end
end

endmodule