`timescale 1ns/1ps

module divider_top #(
    parameter int WIDTH=8,
    parameter int CNT_WIDTH=$clog2(WIDTH),
    parameter int FRAC_BITS=4,
    parameter int EXTENDED_WIDTH=WIDTH+FRAC_BITS
)(
    input  logic                 clk,
    input  logic                 rst_n,
    input  logic                 start,

    input  logic [WIDTH-1:0]     dividend,
    input  logic [WIDTH-1:0]     divisor,

    output logic                 done,
    output logic                 busy,
    output logic                 div_by_zero,
    output logic [EXTENDED_WIDTH-1:0]     raw_q
);
    //wires between prescaler and divider_engine
    logic                 early_done;
    logic [WIDTH-1:0]     early_q;
    logic [EXTENDED_WIDTH-1:0]     extended_dividend;
    logic [WIDTH-1:0]     scaled_divisor;
    logic [$clog2(EXTENDED_WIDTH)+1:0]   num_steps;
    logic [CNT_WIDTH-1:0] out_dvd_zeros;

    // Prescaler instance
    prescaler #(
        .WIDTH          (WIDTH),
        .CNT_WIDTH      (CNT_WIDTH),
        .FRAC_BITS      (FRAC_BITS)
    ) u_prescaler (
        .dividend       (dividend),
        .divisor        (divisor),
        .early_done     (early_done),
        .div_by_zero    (div_by_zero),
        .early_q        (early_q),
        .extended_dividend(extended_dividend),
        .scaled_divisor (scaled_divisor),
        .num_steps      (num_steps),
        .out_dvd_zeros  (out_dvd_zeros)
    );

    // Divider Engine instance
    divider_engine #(
        .WIDTH          (WIDTH),
        .CNT_WIDTH      (CNT_WIDTH),
        .FRAC_BITS      (FRAC_BITS)
    ) u_divider_engine (
        .clk            (clk),
        .rst_n          (rst_n),
        .start          (start),
        .extended_dividend(extended_dividend),
        .scaled_divisor (scaled_divisor),
        .early_done     (early_done),
        .div_by_zero    (div_by_zero),
        .early_q        (early_q),
        .num_steps      (num_steps),
        .out_dvd_zeros  (out_dvd_zeros),
        .done           (done),
        .busy           (busy),
        .raw_q          (raw_q)
);

endmodule