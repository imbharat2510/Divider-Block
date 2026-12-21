`timescale 1ns/1ps

module divider_engine #(
    parameter int WIDTH=8,
    parameter int CNT_WIDTH=$clog2(WIDTH),
    parameter int FRAC_BITS=4,
    parameter int EXTENDED_WIDTH=WIDTH+FRAC_BITS
)(
    input  logic                 clk,
    input  logic                 rst_n,
    input  logic                 start,
    
    input  logic [EXTENDED_WIDTH-1:0]     extended_dividend,
    input  logic [WIDTH-1:0]     scaled_divisor,
    input  logic                 early_done,
    input  logic                 div_by_zero,
    input  logic [WIDTH-1:0]     early_q,
    input  logic [$clog2(EXTENDED_WIDTH)+1:0]   num_steps,
    input  logic [CNT_WIDTH-1:0] out_dvd_zeros,

    output logic                 done,
    output logic                 busy,
    output logic [EXTENDED_WIDTH-1:0]     raw_q
);  

    typedef enum logic [1:0] {
        S_IDLE    = 2'b00,
        S_DIV     = 2'b01,
        S_RESTORE = 2'b10,
        S_DONE    = 2'b11
    } state_t;

    state_t curr_state, next_state;

    localparam int STEP_W = $clog2(EXTENDED_WIDTH) + 2;

    // Datapath Registers
    logic [EXTENDED_WIDTH:0]       a_reg;         // N+1 bits for sign handling
    logic [EXTENDED_WIDTH-1:0]     q_reg;         // Quotient / Shift register
    logic [EXTENDED_WIDTH-1:0]     m_reg;         // Divisor register
    logic [STEP_W:0]   cnt_reg;       // Step down-counter
    logic [CNT_WIDTH-1:0] dvd_zeros_reg; // Number of leading zeros in dividend

    // Control wires (FSM -> Datapath)
    logic load_en;
    logic div_step_en;
    logic restore_en;
    

    // Status wire (Datapath -> FSM)
    logic cnt_is_done;

    logic start_prev;

    logic             a_sign;
    logic [EXTENDED_WIDTH-1:0] a_mag;

    assign a_sign = a_reg[EXTENDED_WIDTH];
    assign a_mag  = a_reg[EXTENDED_WIDTH-1:0];

    logic [EXTENDED_WIDTH:0] shifted_a;
    logic [EXTENDED_WIDTH:0] alu_result;

    assign shifted_a   = {a_mag, q_reg[EXTENDED_WIDTH-1]};
    assign alu_result  = (a_sign) ? (shifted_a + {1'b0, m_reg}) : (shifted_a - {1'b0, m_reg});
    assign cnt_is_done = (cnt_reg == 1'b1);

    logic [EXTENDED_WIDTH-1:0] dynamic_mask;
    logic [EXTENDED_WIDTH:0]   mask_shifted;
    assign mask_shifted = ({{EXTENDED_WIDTH{1'b0}}, 1'b1} << num_steps) - 1'b1;
    assign dynamic_mask = mask_shifted[EXTENDED_WIDTH-1:0];

    //start logic
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)  begin
            start_prev    <= '0;
        end else begin
            start_prev    <= start;
        end
    end

    logic start_posedge;
    assign start_posedge = start & ~start_prev;

    // Datapath Registers
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a_reg         <= '0;
            q_reg         <= '0;
            dvd_zeros_reg <= '0;
            m_reg         <= '0;
            cnt_reg       <= '0;
        end else if (load_en) begin
            if (early_done) begin
                q_reg         <= early_q;
                dvd_zeros_reg <= '0;
            end else begin
                a_reg         <= '0;
                q_reg         <= extended_dividend;
                m_reg         <= (EXTENDED_WIDTH)'(scaled_divisor);
                cnt_reg       <= num_steps;
                dvd_zeros_reg <= out_dvd_zeros;
            end
        end else if (div_step_en) begin
            a_reg   <= alu_result;
            q_reg   <= {q_reg[EXTENDED_WIDTH-2:0], ~alu_result[EXTENDED_WIDTH]};
            cnt_reg <= cnt_reg - 1'b1;
        end else if (restore_en) begin
            a_reg   <= a_reg + {1'b0, m_reg};
        end
    end

    // FSM State Register (Sequential)
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            curr_state <= S_IDLE;
        end else begin
            curr_state <= next_state;
        end
    end

    // FSM Controller & Combinational Outputs
    always_comb begin
        next_state  = curr_state;
        load_en     = 1'b0;
        div_step_en = 1'b0;
        restore_en  = 1'b0;
        busy        = 1'b1;
        done        = 1'b0;

        case (curr_state)
            S_IDLE: begin
                busy = 1'b0;
                if (start_posedge) begin
                    load_en = 1'b1;
                    if (early_done) begin
                        next_state = S_DONE;
                    end else begin
                        next_state = S_DIV;
                    end
                end
            end

            S_DIV: begin
                div_step_en = 1'b1;
                if (cnt_is_done) begin
                    next_state = S_RESTORE;
                end
            end

            S_RESTORE: begin
                if (a_sign) begin
                    restore_en = 1'b1;
                end
                next_state = S_DONE;
            end

            S_DONE: begin
                busy = 1'b0;
                done = 1'b1;
                if (!start) begin
                    next_state = S_IDLE;
                end
            end

            default: next_state = S_IDLE;
        endcase

        if (early_done) begin
            raw_q = q_reg;
        end else begin
            raw_q = q_reg & dynamic_mask;
        end
    end

endmodule
