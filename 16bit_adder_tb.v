`timescale 1ns/1ps

module sumador_serie_tb;

    reg clk;
    reg reset;
    reg start;

    reg [15:0] Op1;
    reg [15:0] Op2;
    reg carry_in;

    wire [15:0] Add;
    wire carry_out;
    wire sum_done;

    _16bit_adder DUT (
        .clk(clk),
        .reset(reset),
        .start(start),
        .op1(Op1),
        .op2(Op2),
        .carry_in(carry_in),
        .add(Add),
        .carry_out(carry_out),
        .sum_done(sum_done)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task probar_suma;
        input [15:0] a;
        input [15:0] b;
        input        ci;
        input [15:0] esperado;
        input        cout_esperado;

        begin
            @(negedge clk);
            Op1 = a;
            Op2 = b;
            carry_in = ci;
            start = 1'b1;

            @(negedge clk);
            start = 1'b0;

            wait (sum_done == 1'b1);
            #1;

            $display("----------------------------------");
            $display("Op1       = %h", a);
            $display("Op2       = %h", b);
            $display("carry_in  = %b", ci);
            $display("Add       = %h", Add);
            $display("carry_out = %b", carry_out);

            if ((Add === esperado) &&
                (carry_out === cout_esperado))
                $display("PRUEBA CORRECTA");
            else
                $display("PRUEBA INCORRECTA");

            @(negedge clk);
        end
    endtask

    initial begin

        reset = 1'b1;
        start = 1'b0;
        Op1 = 16'b0;
        Op2 = 16'b0;
        carry_in = 1'b0;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        probar_suma(
            16'h0071, 16'h00D0, 1'b0,
            16'h0141, 1'b0
        );

        probar_suma(
            16'h0005, 16'h0007, 1'b0,
            16'h000D, 1'b0
        );

        probar_suma(
            16'hFFFF, 16'h0001, 1'b0,
            16'h0000, 1'b1
        );

        probar_suma(
            16'h0000, 16'h0000, 1'b0,
            16'h0000, 1'b0
        );

        $display("FIN DE LA SIMULACION");
        $finish;
    end

endmodule
