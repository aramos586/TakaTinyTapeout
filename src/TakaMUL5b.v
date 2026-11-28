
`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Engineer: Raul Eduardo Ramirez Rojas
// 
// Create Date: 28.11.2026 10:06:19
// Module Name: TakaMUL5b
// Project Name: TakaALU
// Description: Sequential signed multiplier using shift-and-add algorithm
//////////////////////////////////////////////////////////////////////////////////

module TakaMUL5b (
    input  wire              clk,
    input  wire              reset,
    input  wire              start,
    input  wire signed [4:0] op_a,
    input  wire signed [4:0] op_b,
    output reg         [8:0] result_mag,
    output reg               result_sign,
    output reg               done
);

    localparam IDLE     = 2'b00,
               MULTIPLY = 2'b01,
               FINISH   = 2'b10;

    reg [1:0] state;
    reg       start_prev;
    wire      start_edge = start && !start_prev;

    reg       sign_res;
    reg [8:0] multiplicand;
    reg [4:0] multiplier;
    reg [8:0] acc;
    reg [2:0] bit_count;

    wire [4:0] abs_a = op_a[4] ? (~op_a + 5'd1) : op_a;
    wire [4:0] abs_b = op_b[4] ? (~op_b + 5'd1) : op_b;

    always @(posedge clk) begin
        if (reset) begin
            state        <= IDLE;
            start_prev   <= 1'b0;
            sign_res     <= 1'b0;
            multiplicand <= 9'd0;
            multiplier   <= 5'd0;
            acc          <= 9'd0;
            bit_count    <= 3'd0;
            result_mag   <= 9'd0;
            result_sign  <= 1'b0;
            done         <= 1'b0;
        end else begin
            start_prev <= start;

            case (state)
                IDLE: begin
                    done <= 1'b0;
                    if (start_edge) begin
                        sign_res     <= op_a[4] ^ op_b[4];
                        multiplicand <= {4'd0, abs_a};
                        multiplier   <= abs_b;
                        acc          <= 9'd0;
                        bit_count    <= 3'd0;
                        state        <= MULTIPLY;
                    end
                end

                MULTIPLY: begin
                    if (multiplier[0] == 1'b1) begin
                        acc <= acc + multiplicand;
                    end
                    multiplicand <= multiplicand << 1;
                    multiplier   <= multiplier >> 1;

                    if (bit_count == 3'd4) begin
                        state <= FINISH;
                    end else begin
                        bit_count <= bit_count + 3'd1;
                    end
                end

                FINISH: begin
                    result_sign <= (acc == 9'd0) ? 1'b0 : sign_res;
                    result_mag  <= acc[8:0];
                    done        <= 1'b1;
                    state       <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule

