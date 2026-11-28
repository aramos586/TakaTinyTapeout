
`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Engineer: Andres Ramos Calderon
//
// Module Name: tt_um_TakaALU5b
// Project Name: TakaALU
// Description: 5-bit signed ALU
//////////////////////////////////////////////////////////////////////////////////

module tt_um_TakaALU5b (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    // Operation encoding
    parameter ADD      = 4'b0000;
    parameter SUB      = 4'b0001;
    parameter MUL      = 4'b0010;
    parameter DIV      = 4'b0011;
    parameter AND      = 4'b0100;
    parameter OR       = 4'b0101;
    parameter XOR      = 4'b0110;
    parameter A_NOT    = 4'b0111;
    parameter B_NOT    = 4'b1000;
    parameter ENC      = 4'b1001;
    parameter LSHIFT_A = 4'b1010;
    parameter RSHIFT_A = 4'b1011;
    parameter LSHIFT_B = 4'b1100;
    parameter RSHIFT_B = 4'b1101;
    parameter A_WRITE  = 4'b1110;
    parameter B_WRITE  = 4'b1111;

    parameter [7:0] ENCRYPTION_KEY = 8'hAE;

    // FSM states
    parameter IDLE = 2'b00;
    parameter BUSY = 2'b01;
    parameter DONE = 2'b10;

    reg [1:0] state;

    // Input signals
    wire [4:0] data_in = ui_in[4:0];
    wire start = ui_in[5];
    wire [3:0] opcode = uio_in[3:0];

    // Internal operand registers
    reg signed [4:0] a;
    reg signed [4:0] b;

    // Arithmetic intermediate results
    wire signed [7:0] add_result;
    wire signed [7:0] sub_result;

    // Full Adder signals
    wire sub_mode;
    wire [7:0] adder_a;
    wire [7:0] adder_b;
    wire [8:0] carry;
    wire [7:0] adder_sum;

    // Arithmetic magnitude and sign
    wire signed [7:0] arithmetic_result;
    wire [7:0] arithmetic_magnitude;
    reg arithmetic_sign;

    assign arithmetic_result = adder_sum;

    assign arithmetic_magnitude =
        arithmetic_result[7]
        ? -arithmetic_result
        : arithmetic_result;

    // Logic operation results
    wire [4:0] and_result = a & b;
    wire [4:0] or_result  = a | b;
    wire [4:0] xor_result = a ^ b;

    wire [4:0] a_not_result = ~a;
    wire [4:0] b_not_result = ~b;

    // Output registers
    reg [7:0] result;
    reg carry_out;
    reg overflow;
    reg sign;
    reg zero;
    reg finish;

    // ==========================================
    // MULTIPLIER INTERFACE
    // ==========================================

    wire mul_start = (state == IDLE) && start && (opcode == MUL);

    wire [8:0] mul_result_mag;
    wire mul_result_sign;
    wire mul_done;

    wire signed [9:0] mul_signed_result =
        mul_result_sign
        ? -$signed({1'b0, mul_result_mag})
        :  $signed({1'b0, mul_result_mag});

    wire mul_overflow =
        (mul_signed_result > 10'sd127) ||
        (mul_signed_result < -10'sd128);

    TakaMUL5b multiplier (
        .clk(clk),
        .reset(~rst_n),
        .start(mul_start),
        .op_a(a),
        .op_b(b),
        .result_mag(mul_result_mag),
        .result_sign(mul_result_sign),
        .done(mul_done)
    );

    // ==========================================
    // DIVIDER INTERFACE
    // ==========================================

    wire div_start = (state == IDLE) && start && (opcode == DIV);

    wire signed [5:0] div_quotient;
    wire signed [4:0] div_remainder;
    wire div_done;
    wire div_zero;

    TakaDIV5b divider (
        .clk(clk),
        .reset(~rst_n),
        .start(div_start),
        .dividend(a),
        .divisor(b),
        .quotient(div_quotient),
        .remainder(div_remainder),
        .done(div_done),
        .div_zero(div_zero)
    );

    // ==========================================
    // ADD / SUB - 8-BIT FULL ADDER
    // ==========================================

    assign sub_mode = (opcode == SUB);

    // Sign extension from 5 bits to 8 bits
    assign adder_a = {{3{a[4]}}, a};
    assign adder_b = {{3{b[4]}}, b} ^ {8{sub_mode}};

    // Initial carry: 0 for addition, 1 for subtraction
    assign carry[0] = sub_mode;

    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : FULL_ADDER

            assign adder_sum[i] =
                adder_a[i] ^ adder_b[i] ^ carry[i];

            assign carry[i+1] =
                (adder_a[i] & adder_b[i]) |
                (carry[i] & (adder_a[i] ^ adder_b[i]));

        end
    endgenerate

    assign add_result = adder_sum;
    assign sub_result = adder_sum;

    // ==========================================
    // FSM
    // ==========================================

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            state <= IDLE;

            a <= 5'sd0;
            b <= 5'sd0;

            result <= 8'b0;

            carry_out <= 1'b0;
            overflow <= 1'b0;
            sign <= 1'b0;
            zero <= 1'b0;
            finish <= 1'b0;
            arithmetic_sign <= 1'b0;

        end else begin

            case (state)

                // Wait for start
                IDLE: begin
                    finish <= 1'b0;

                    if (start) begin

                        if (opcode == A_WRITE) begin
                            a <= data_in;
                            state <= IDLE;
                        end

                        else if (opcode == B_WRITE) begin
                            b <= data_in;
                            state <= IDLE;
                        end

                        else begin
                            state <= BUSY;
                        end
                    end
                end

                // Execute selected operation
                BUSY: begin

                    case (opcode)

                        ADD: begin
                            result <= arithmetic_magnitude;
                            arithmetic_sign <= arithmetic_result[7];

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        SUB: begin
                            result <= arithmetic_magnitude;
                            arithmetic_sign <= arithmetic_result[7];

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        MUL: begin
                            if (mul_done) begin
                                result <= mul_signed_result[7:0];

                                carry_out <= 1'b0;
                                overflow <= mul_overflow;

                                state <= DONE;
                            end
                        end

                        DIV: begin
                            if (div_done) begin
                                result <= {div_remainder[3:0],
                                           div_quotient[3:0]};

                                carry_out <= 1'b0;
                                overflow <= div_zero;

                                state <= DONE;
                            end
                        end

                        AND: begin
                            result <= {{3{and_result[4]}},
                                       and_result};

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        OR: begin
                            result <= {{3{or_result[4]}},
                                       or_result};

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        XOR: begin
                            result <= {{3{xor_result[4]}},
                                       xor_result};

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        A_NOT: begin
                            result <= {{3{a_not_result[4]}},
                                       a_not_result};

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        B_NOT: begin
                            result <= {{3{b_not_result[4]}},
                                       b_not_result};

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        ENC: begin
                            result <= {a[3:0], b[3:0]} ^
                                      ENCRYPTION_KEY;

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        LSHIFT_A: begin
                            result <= {3'b000, a[4:0] << 1};

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        RSHIFT_A: begin
                            result <= {3'b000, a[4:0] >> 1};

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        LSHIFT_B: begin
                            result <= {3'b000, b[4:0] << 1};

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        RSHIFT_B: begin
                            result <= {3'b000, b[4:0] >> 1};

                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                        default: begin
                            result <= 8'b0;
                            carry_out <= 1'b0;
                            overflow <= 1'b0;

                            state <= DONE;
                        end

                    endcase
                end

                // Signal completion
                DONE: begin
                    if (opcode == ADD || opcode == SUB)
                        sign <= arithmetic_sign;
                    else
                        sign <= result[7];

                    zero <= (result == 8'b0);

                    finish <= 1'b1;
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

    // ==========================================
    // OUTPUT ASSIGNMENTS
    // ==========================================

    assign uo_out = result;

    assign uio_out[7] = overflow;
    assign uio_out[6] = carry_out;
    assign uio_out[5] = sign;
    assign uio_out[4] = zero;
    assign uio_out[3:0] = 4'b0000;

    assign uio_oe = 8'b11110000;

    wire _unused = &{ena, 1'b0};

endmodule
