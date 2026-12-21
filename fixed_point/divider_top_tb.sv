`timescale 1ns/1ps

module divider_top_tb;

    localparam int WIDTH       = 8;
    localparam int CNT_WIDTH   = $clog2(WIDTH);
    localparam time CLK_PERIOD = 10ns;
    localparam int FRAC_BITS   = 4;
    localparam int EXTENDED_WIDTH=WIDTH+FRAC_BITS;

    logic                 clk;
    logic                 rst_n;
    logic                 start;
    logic [WIDTH-1:0]     dividend;
    logic [WIDTH-1:0]     divisor;

    logic                 done;
    logic                 busy;
    logic                 div_by_zero;
    logic [EXTENDED_WIDTH-1:0]     raw_q;

    // DUT Instantiation
    divider_top #(
        .WIDTH    (WIDTH),
        .CNT_WIDTH(CNT_WIDTH),
        .FRAC_BITS(FRAC_BITS)
    ) dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .start      (start),
        .dividend   (dividend),
        .divisor    (divisor),
        .done       (done),
        .busy       (busy),
        .div_by_zero(div_by_zero),
        .raw_q      (raw_q)
    );

    // 100MHz Clock Generation
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test sequence task
    task automatic execute_division(
        input logic [WIDTH-1:0] in_dvd,
        input logic [WIDTH-1:0] in_dvs
    );
        @(posedge clk);
        while (busy) @(posedge clk);

        dividend <= in_dvd;
        divisor  <= in_dvs;
        start    <= 1'b1;

        @(posedge clk);
        start    <= 1'b0;

        while (!done) @(posedge clk);

        $display("Input: %0d / %0d ==> raw_q = %0d (%.4f), div_by_zero = %0b",
         in_dvd, in_dvs, raw_q, $itor(raw_q) / (1 << FRAC_BITS), div_by_zero);
        @(posedge clk);
    endtask

    initial begin
        $dumpfile("waveform.vcd");
        $dumpvars(0, divider_top_tb);

        // Reset
        rst_n    = 1'b0;
        start    = 1'b0;
        dividend = '0;
        divisor  = '0;
        repeat (3) @(posedge clk);
        rst_n    = 1'b1;
        repeat (2) @(posedge clk);

        $display("\n--- Starting Divider Top Simulation ---");
        execute_division(8'd221,  8'd43);
        execute_division(8'd100, 8'd0);
        execute_division(8'd175,   8'd5);
        execute_division(8'd5,   8'd12);
        execute_division(8'd45,  8'd0);
        execute_division(8'd255, 8'd1);
        $display("--- Simulation Complete ---\n");

        $finish;
    end

endmodule

// iverilog -g2012 -o sim_divider lzc.sv prescaler.sv divider_engine.sv divider_top.sv divider_top_tb.sv
// vvp sim_divider
// gtkwave waveform.vcd