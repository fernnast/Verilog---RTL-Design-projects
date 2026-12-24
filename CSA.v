module CSA (
    input wire [3:0] A, input wire [3:0] B,
    input wire Cin,
    output wire [3:0] Sum,
    output wire Cout
);
    wire carry; 
    wire carry_real;    

    full_adder full_adder_0 (.a(A[0]), .b(B[0]), .cin(Cin), 
										.sum(Sum[0]), .cout(carry));
    full_adder full_adder_1 (.a(A[1]), .b(B[1]), .cin(carry), 
									.sum(Sum[1]), .cout(carry_real));
   
    wire [1:0] sum_opt0, sum_opt1; 
    wire cout_opt0, cout_opt1;     
   
    conditional_adder conditional_adder_0 (.A(A[3:2]), .B(B[3:2]), 
	.S_0(sum_opt0), .S_1(sum_opt1), .C_0(cout_opt0), .C_1(cout_opt1));
    
    assign Sum[3:2] = (carry_real) ? sum_opt1  : sum_opt0;
    assign Cout     = (carry_real) ? cout_opt1 : cout_opt0;
endmodule                                                                               