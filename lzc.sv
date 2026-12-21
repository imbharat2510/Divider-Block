`timescale 1ns/1ps

module lzc #(
    parameter WIDTH     = 8,
    parameter CNT_WIDTH =$clog2(WIDTH)
)(
    input  logic [WIDTH-1:0]     in,
    output logic [CNT_WIDTH-1:0] cnt,
    output logic                 all_zeros
);

    assign all_zeros = (in == {WIDTH{1'b0}});

    always_comb begin
        cnt = '0;
        for (int i = 0; i < WIDTH; i++) begin
            if (in[i]) begin
                cnt = CNT_WIDTH'(WIDTH - 1 - i);
            end
        end
    end

endmodule