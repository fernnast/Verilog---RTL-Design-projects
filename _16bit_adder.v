module _16bit_adder (
	input wire clk, reset, start, carry_in,
	input wire [15:0] op1,
	input wire [15:0] op2,
	
	output wire [15:0] add,
	output wire sum_done,
	output reg carry_out
);


	localparam S1 = 2'b00;
	localparam S2 = 2'b01; //estados
	localparam S3 = 2'b11;
	
	reg [1:0] estado;
	reg [1:0] siguiente_estado;
	reg [15:0] op1_reg;
	reg [15:0] op2_reg;
	reg [15:0] resultado_reg;
	reg carry_reg;
	reg [3:0] contador_sum;
	
	wire suma_bit;
	wire carry_siguiente;
	
	wire X;
	assign X = (contador_sum == 4'd15);
	
	assign add = resultado_reg;
	assign sum_done = (estado == S3);
	
	full_adder FA (.a(op1_reg[contador_sum]), 
					.b(op2_reg[contador_sum]), 
					.cin(carry_reg),
					.sum(suma_bit),
					.cout(carry_siguiente)
	);
	
	always @(*) begin
		siguiente_estado = estado;
		
		case(estado)
			
			S1: begin
				 if  (start == 1'b1)
						siguiente_estado = S2;
				 else 
						siguiente_estado = S1;
			end 
				 
			S2: begin
				 if (X == 1'b0)
                 siguiente_estado = S2;
             else
                 siguiente_estado = S3;
         end

         S3: begin
                 siguiente_estado = S1;
         end

         default: begin
                 siguiente_estado = S1;
         end

        endcase
    end
	
	
	always @(posedge clk or posedge reset) begin
        if (reset)
            estado <= S1;
        else
            estado <= siguiente_estado;
    end
	
	always @(posedge clk or posedge reset) begin
        if (reset) begin
            op1_reg       <= 16'b0;
            op2_reg       <= 16'b0;
            resultado_reg <= 16'b0;
            carry_reg     <= 1'b0;
            carry_out     <= 1'b0;
            contador_sum  <= 4'd0;
        end
        else begin
            case (estado)
					 S1: begin
                    if (start == 1'b1) begin
                        op1_reg       <= op1;
                        op2_reg       <= op2;
                        resultado_reg <= 16'b0;
                        carry_reg     <= carry_in;
                        carry_out     <= 1'b0;
                        contador_sum  <= 4'd0;
                    end
                end
	
					 S2: begin
                    resultado_reg[contador_sum] <= suma_bit;

                    carry_reg <= carry_siguiente;

                    if (contador_sum < 4'd15) begin
                        contador_sum <= contador_sum + 1'b1;
                    end
                    else begin
                        carry_out <= carry_siguiente;
                    end
                end
					
					S3: begin
                end

                default: begin
                    contador_sum <= 4'd0;
                end

            endcase
        end
    end

endmodule