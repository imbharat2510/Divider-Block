`timescale 1ns/1ps

module prescaler #(
    parameter int WIDTH=8,
    parameter int CNT_WIDTH=$clog2(WIDTH)
)(
    input logic [WIDTH-1:0] dividend,
    input logic [WIDTH-1:0] divisor,

    output logic early_done,
    output logic div_by_zero,
    output logic [WIDTH-1:0] early_q,
    output logic [WIDTH-1:0] early_r,

    output logic [WIDTH-1:0] scaled_dividend,
    output logic [WIDTH-1:0] scaled_divisor,
    output logic [CNT_WIDTH:0] num_steps,
    output logic [CNT_WIDTH-1:0] out_dvd_zeros
);

    logic dvd_all_zeros;
    logic [CNT_WIDTH-1:0] dvd_zeros;
    logic dvs_all_zeros;
    logic [CNT_WIDTH-1:0] dvs_zeros;

    lzc #(.WIDTH(WIDTH)) lzc_dvd(
        .in(dividend),
        .cnt(dvd_zeros),
        .all_zeros(dvd_all_zeros)
    );

    lzc #(.WIDTH(WIDTH)) lzc_dvs( 
        .in(divisor), 
        .cnt(dvs_zeros), 
        .all_zeros(dvs_all_zeros) 
    ); 


    assign scaled_dividend = dividend<<dvd_zeros;
    assign scaled_divisor = divisor;
    assign out_dvd_zeros = dvd_zeros;


    always_comb begin
        div_by_zero=1'b0;
        early_done=1'b0;
        early_q='0;
        early_r=dividend;
        num_steps='0;
        if(dvs_all_zeros) begin //divide by zero case
            div_by_zero=1'b1;
            early_done=1'b1;
            early_q='0;
            early_r='0;
        end else if(dvd_all_zeros) begin //dividend all zero case
            early_done=1'b1;
            early_q='0;
            early_r='0;
        end else if (dividend < divisor) begin
            early_done = 1'b1;
            early_q    = '0;
            early_r    = dividend;
        end else begin
            early_done = 1'b0;
            num_steps  = (CNT_WIDTH+1)'(WIDTH) - {1'b0, dvd_zeros};        
        end
    end
endmodule

