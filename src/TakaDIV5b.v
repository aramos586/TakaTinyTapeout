
`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Engineer: Gustavo Velazquez
//
// Module Name: TakaDIV5b
// Project Name: TakaALU
// Description: Sequential signed divider using restoring division algorithm
//////////////////////////////////////////////////////////////////////////////////

module TakaDIV5b (
    input  wire              clk,
    input  wire              reset,
    input  wire              start,
    input  wire signed [4:0] dividend,
    input  wire signed [4:0] divisor,
    output reg  signed [5:0] quotient,
    output reg  signed [4:0] remainder,
    output reg                done,
    output reg                div_zero
);

    localparam IDLE      = 2'b00,
               CALCULATE = 2'b01,
               FINISH    = 2'b10;

    reg [1:0] state;

    reg       start_prev;
    wire      start_edge = start && !start_prev;

    reg       dividend_sign;
    reg       divisor_sign;

    reg [4:0] quotient_work;
    reg [4:0] divisor_mag;

    reg [5:0] partial_remainder;
    reg [2:0] step_count;

    wire [4:0] abs_dividend = 
        dividend[4] ? (~dividend + 5'd1) : dividend;

    wire [4:0] abs_divisor = 
        divisor[4] ? (~divisor + 5'd1) : divisor;

    wire [5:0] shifted_remainder =
        {partial_remainder[4:0], quotient_work[4]};

    wire [5:0] subtract_result =
        shifted_remainder - {1'b0, divisor_mag};

    function [4:0] apply_sign5;
        input [4:0] magnitude;
        input        negative;
        reg signed [5:0] extended_value;
        begin
            if (magnitude == 5'd0) begin
                apply_sign5 = 5'sd0;
            end else if (negative) begin
                extended_value = -$signed({1'b0, magnitude});
                apply_sign5 = extended_value[4:0];
            end else begin
                apply_sign5 = magnitude;
            end
        end
    endfunction

    function signed [5:0] apply_sign6;
        input [4:0] magnitude;
        input        negative;
        reg signed [6:0] extended_value;
        begin
            if (magnitude == 5'd0) begin
                apply_sign6 = 6'sd0;
            end else if (negative) begin
                extended_value = -$signed({2'b00, magnitude});
                apply_sign6 = extended_value[5:0];
            end else begin
                apply_sign6 = {1'b0, magnitude};
            end
        end
    endfunction

    always @(posedge clk) begin
        if (reset) begin
            state             <= IDLE;
            start_prev        <= 1'b0;

            dividend_sign     <= 1'b0;
            divisor_sign      <= 1'b0;

            quotient_work     <= 5'd0;
            divisor_mag       <= 5'd0;
            partial_remainder <= 6'd0;
            step_count        <= 3'd0;

            quotient          <= 6'sd0;
            remainder         <= 5'sd0;
            done              <= 1'b0;
            div_zero          <= 1'b0;
        end else begin
            start_prev <= start;
            done       <= 1'b0;

            case (state)

                IDLE: begin
                    if (start_edge) begin
                        if (divisor == 5'sd0) begin
                            div_zero <= 1'b1;
                            quotient <= 6'sd0;
                            remainder <= dividend;
                            done     <= 1'b1;
                            state    <= IDLE;
                        end else begin
                            div_zero          <= 1'b0;
                            dividend_sign     <= dividend[4];
                            divisor_sign     <= divisor[4];

                            quotient_work     <= abs_dividend;
                            divisor_mag       <= abs_divisor;
                            partial_remainder <= 6'd0;
                            step_count        <= 3'd5;

                            state             <= CALCULATE;
                        end
                    end
                end

                CALCULATE: begin
                    if (subtract_result[5] == 1'b0) begin
                        partial_remainder <= subtract_result;
                        quotient_work    <= {quotient_work[3:0], 1'b1};
                    end else begin
                        partial_remainder <= shifted_remainder;
                        quotient_work    <= {quotient_work[3:0], 1'b0};
                    end

                    if (step_count == 3'd1) begin
                        state <= FINISH;
                    end else begin
                        step_count <= step_count - 3'd1;
                    end
                end

                FINISH: begin
                    quotient  <= apply_sign6(
                                      quotient_work,
                                      dividend_sign ^ divisor_sign
                                  );

                    remainder <= apply_sign5(
                                      partial_remainder[4:0],
                                      dividend_sign
                                  );

                    done     <= 1'b1;
                    state    <= IDLE;
                end

                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

endmodule
