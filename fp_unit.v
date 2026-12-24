module fp_unit #(
    parameter [3:0] OP = 4'd4 // 4 = Multiplicación, 5 = Suma, 6 = Resta
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] a,
    input  wire [31:0] b,
    output wire        done,
    output wire [31:0] result
);
    fp_mult u0 (
        .clk       (clk),
        .clk_en    (1'b1),
        .dataa     (a),
        .datab     (b),
        .n         (OP),
        .reset     (~rst_n),
        .reset_req (1'b0),
        .start     (start),
        .done      (done),
        .result    (result)
    );
endmodule