## How it works

TakaALU5b is a 5-bit signed Arithmetic Logic Unit (ALU) that performs arithmetic, logical, and bitwise operations on two input operands. The operands are represented using 5-bit two's complement, allowing values from -16 to +15.

The ALU uses a sequential control scheme. Each operand is loaded independently, and an operation is executed after both operands have been stored.

The supported operations are:

| Opcode | Operation |
|:---:|---|
| `0000` | Addition (A + B) |
| `0001` | Subtraction (A - B) |
| `0010` | Multiplication (A × B) |
| `0011` | Division (A / B) |
| `0100` | Bitwise AND |
| `0101` | Bitwise OR |
| `0110` | Bitwise XOR |
| `0111` | Bitwise NOT of A |
| `1000` | Bitwise NOT of B |
| `1001` | Encryption operation |
| `1010` | Left shift of A |
| `1011` | Right shift of A |
| `1100` | Left shift of B |
| `1101` | Right shift of B |
| `1110` | Load operand A |
| `1111` | Load operand B |

The operation is selected through `uio_in[3:0]`. The input bus `ui_in[4:0]` carries the operand data, while `ui_in[5]` acts as the start signal.

The ALU is controlled by a finite state machine with three states: **IDLE**, **BUSY**, and **DONE**. In the IDLE state, the circuit can load an operand or start an operation. During BUSY, the selected operation is performed. Once completed, the circuit enters DONE and updates the output flags before returning to IDLE.

The main result is available through `uo_out[7:0]`. The upper four bits of `uio_out` provide status information:

- `uio_out[7]`: Overflow or division-by-zero indicator.
- `uio_out[6]`: Carry-out.
- `uio_out[5]`: Sign indicator.
- `uio_out[4]`: Zero indicator.

For addition and subtraction, the result is represented as an unsigned magnitude in `uo_out`, while its sign is reported separately through `uio_out[5]`. Multiplication and division use their respective result representations.

The design uses an active-low reset signal (`rst_n`) to initialize the internal registers and control logic.

## How to test

1. Apply a clock signal to the design and set `rst_n` low to reset the ALU. Then return `rst_n` high.
2. Load the first operand:
   - Set `uio_in[3:0]` to `1110` (A_WRITE).
   - Place the 5-bit operand value on `ui_in[4:0]`.
   - Set `ui_in[5]` high to initiate the load operation.
   - Return `ui_in[5]` low after the load is initiated.
3. Load the second operand:
   - Set `uio_in[3:0]` to `1111` (B_WRITE).
   - Place the second operand on `ui_in[4:0]`.
   - Set `ui_in[5]` high, then return it low.
4. Select the desired operation by setting its opcode on `uio_in[3:0]`.
5. Set `ui_in[5]` high to start the operation, then return it low.
6. Wait for the operation to complete. Read the result from `uo_out[7:0]` and the status flags from `uio_out[7:4]`.

For negative operands, use 5-bit two's complement representation. For example, -3 is represented as `11101`, while +3 is represented as `00011`.

For division, the result bus contains the remainder in `uo_out[7:4]` and the quotient in `uo_out[3:0]`. The division-by-zero condition is indicated by `uio_out[7]`.

## External hardware

No external hardware is required. The design uses only the standard TinyTapeout input and output interfaces.
