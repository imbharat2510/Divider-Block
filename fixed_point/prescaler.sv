`timescale 1ns/1ps

module prescaler #(
    parameter int WIDTH=8,
    parameter int CNT_WIDTH=$clog2(WIDTH),
    parameter int FRAC_BITS=4,
    parameter int EXTENDED_WIDTH=WIDTH+FRAC_BITS
)(
    input logic [WIDTH-1:0] dividend,
    input logic [WIDTH-1:0] divisor,

    output logic early_done,
    output logic div_by_zero,
    output logic [WIDTH-1:0] early_q,

    output logic [EXTENDED_WIDTH-1:0] extended_dividend,
    output logic [WIDTH-1:0] scaled_divisor,
    output logic [$clog2(EXTENDED_WIDTH)+1:0] num_steps,
    output logic [CNT_WIDTH-1:0] out_dvd_zeros
);

    localparam int STEP_W = $clog2(EXTENDED_WIDTH) + 2;

    logic dvd_all_zeros;
    logic [CNT_WIDTH-1:0] dvd_zeros;
    logic dvs_all_zeros;

    lzc #(.WIDTH(WIDTH)) lzc_dvd(
        .in(dividend),
        .cnt(dvd_zeros),
        .all_zeros(dvd_all_zeros)
    );

    lzc #(.WIDTH(WIDTH)) lzc_dvs( 
        .in(divisor), 
        .all_zeros(dvs_all_zeros) 
    ); 

    logic [WIDTH-1:0] scaled_dividend;
    assign scaled_dividend = dividend<<(dvd_zeros);
    assign extended_dividend ={scaled_dividend, {FRAC_BITS{1'b0}}};
    assign scaled_divisor = divisor;
    assign out_dvd_zeros = dvd_zeros;


    always_comb begin
        div_by_zero=1'b0;
        early_done=1'b0;
        early_q='0;
        num_steps='0;
        if(dvs_all_zeros) begin //divide by zero case
            div_by_zero=1'b1;
            early_done=1'b1;
            early_q='0;
        end else if(dvd_all_zeros) begin //dividend all zero case
            early_done=1'b1;
            early_q='0;
        end else if ({dividend, {FRAC_BITS{1'b0}}} < {{FRAC_BITS{1'b0}}, divisor}) begin
            early_done = 1'b1;
            early_q    = '0;
        end else begin
            early_done = 1'b0;
            num_steps = STEP_W'(WIDTH) - STEP_W'(dvd_zeros) + STEP_W'(FRAC_BITS);     
        end
    end
endmodule

