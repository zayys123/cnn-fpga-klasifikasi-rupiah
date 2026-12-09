module requant_relu_uint8_pipe (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               valid_in,
    input  wire signed [31:0] accumulator,
    input  wire        [31:0] multiplier_q31,
    input  wire signed [7:0]  shift,

    output reg                valid_out,
    output reg         [7:0]  activation_out,
    output reg                saturated,
    output reg                invalid_config
);

    wire signed [8:0] denom_shift_s = 9'sd31 - $signed({shift[7], shift});

    reg        v1, v2, v3;
    reg [31:0] acc_relu_r1;
    reg [31:0] mult_r1;
    reg [5:0]  denom_shift_r1;
    reg        zero_mult_r1;
    reg        invalid_r1;

    (* multstyle = "dsp" *) reg [63:0] product_r2;
    reg [63:0] round_off_r2;
    reg [5:0]  denom_shift_r2;
    reg        zero_mult_r2;
    reg        invalid_r2;

    reg [63:0] rounded_num_r3;
    reg [5:0]  denom_shift_r3;
    reg        zero_mult_r3;
    reg        invalid_r3;

    wire [63:0] shifted_val = rounded_num_r3 >> denom_shift_r3;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            v1             <= 1'b0;
            v2             <= 1'b0;
            v3             <= 1'b0;
            valid_out      <= 1'b0;
            acc_relu_r1    <= 32'd0;
            mult_r1        <= 32'd0;
            denom_shift_r1 <= 6'd0;
            zero_mult_r1   <= 1'b0;
            invalid_r1     <= 1'b0;
            product_r2     <= 64'd0;
            round_off_r2   <= 64'd0;
            denom_shift_r2 <= 6'd0;
            zero_mult_r2   <= 1'b0;
            invalid_r2     <= 1'b0;
            rounded_num_r3 <= 64'd0;
            denom_shift_r3 <= 6'd0;
            zero_mult_r3   <= 1'b0;
            invalid_r3     <= 1'b0;
            activation_out <= 8'd0;
            saturated      <= 1'b0;
            invalid_config <= 1'b0;
        end else begin
            v1 <= valid_in;
            if (valid_in) begin
                acc_relu_r1    <= accumulator[31] ? 32'd0 : accumulator[31:0];
                mult_r1        <= multiplier_q31;
                denom_shift_r1 <= denom_shift_s[5:0];
                zero_mult_r1   <= (multiplier_q31 == 32'd0);
                invalid_r1     <= (multiplier_q31 != 32'd0) &&
                                  ((shift < -8'sd31) || (shift > 8'sd30) || multiplier_q31[31]);
            end

            v2 <= v1;
            if (v1) begin
                product_r2     <= {32'd0, acc_relu_r1} * {32'd0, mult_r1};
                round_off_r2   <= 64'd1 << (denom_shift_r1 - 6'd1);
                denom_shift_r2 <= denom_shift_r1;
                zero_mult_r2   <= zero_mult_r1;
                invalid_r2     <= invalid_r1;
            end

            v3 <= v2;
            if (v2) begin
                rounded_num_r3 <= product_r2 + round_off_r2;
                denom_shift_r3 <= denom_shift_r2;
                zero_mult_r3   <= zero_mult_r2;
                invalid_r3     <= invalid_r2;
            end

            valid_out <= v3;
            if (v3) begin
                if (invalid_r3) begin
                    activation_out <= 8'd0;
                    saturated      <= 1'b0;
                    invalid_config <= 1'b1;
                end else if (zero_mult_r3) begin
                    activation_out <= 8'd0;
                    saturated      <= 1'b0;
                    invalid_config <= 1'b0;
                end else if (|shifted_val[63:8]) begin
                    activation_out <= 8'd255;
                    saturated      <= 1'b1;
                    invalid_config <= 1'b0;
                end else begin
                    activation_out <= shifted_val[7:0];
                    saturated      <= 1'b0;
                    invalid_config <= 1'b0;
                end
            end
        end
    end

endmodule
