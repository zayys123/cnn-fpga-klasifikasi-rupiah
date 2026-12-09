module fc_engine (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               start,

    output reg                input_rd_en,
    output reg  [4:0]         input_rd_addr,
    input  wire [13:0]        input_rd_data,

    output reg                weight_rd_en,
    output reg  [7:0]         weight_rd_addr,
    input  wire signed [7:0]  weight_rd_data,

    output reg                bias_rd_en,
    output reg  [2:0]         bias_rd_addr,
    input  wire signed [31:0] bias_rd_data,

    output reg                output_wr_en,
    output reg  [2:0]         output_wr_addr,
    output reg  signed [31:0] output_wr_data,

    output reg                busy,
    output reg                done,
    output reg                error
);

    localparam [2:0] ST_IDLE        = 3'd0;
    localparam [2:0] ST_BIAS_REQ    = 3'd1;
    localparam [2:0] ST_BIAS_LOAD   = 3'd2;
    localparam [2:0] ST_FEATURE_REQ = 3'd3;
    localparam [2:0] ST_MUL         = 3'd4;
    localparam [2:0] ST_MAC         = 3'd5;
    localparam [2:0] ST_WRITE       = 3'd6;

    reg [2:0] state;
    reg [2:0] class_index;
    reg [4:0] feature_index;

    reg signed [22:0] product_reg;
    reg signed [63:0] accumulator;
    reg signed [31:0] logit_result;

    wire [7:0] weight_addr_calc =
        {1'b0, class_index, 4'd0} + {2'b00, class_index, 3'd0} + {3'd0, feature_index};

    wire signed [14:0] activation_s = $signed({1'b0, input_rd_data});
    (* multstyle = "dsp" *) wire signed [22:0] product_comb = activation_s * weight_rd_data;
    wire signed [63:0] product_ext  = {{41{product_reg[22]}}, product_reg};
    wire signed [63:0] sum_next     = accumulator + product_ext;
    wire signed [63:0] bias_ext     = {{32{bias_rd_data[31]}}, bias_rd_data};
    wire sum_fits_int32             = (sum_next[63:32] == {32{sum_next[31]}});

    always @(*) begin
        input_rd_en    = 1'b0;
        input_rd_addr  = 5'd0;
        weight_rd_en   = 1'b0;
        weight_rd_addr = 8'd0;
        bias_rd_en     = 1'b0;
        bias_rd_addr   = class_index;
        output_wr_en   = 1'b0;
        output_wr_addr = class_index;
        output_wr_data = logit_result;

        case (state)
            ST_BIAS_REQ: begin
                bias_rd_en   = 1'b1;
                bias_rd_addr = class_index;
            end

            ST_FEATURE_REQ: begin
                input_rd_en    = 1'b1;
                input_rd_addr  = feature_index;
                weight_rd_en   = 1'b1;
                weight_rd_addr = weight_addr_calc;
            end

            ST_WRITE: begin
                output_wr_en   = 1'b1;
                output_wr_addr = class_index;
                output_wr_data = logit_result;
            end

            default: begin
            end
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state         <= ST_IDLE;
            class_index   <= 3'd0;
            feature_index <= 5'd0;
            product_reg   <= 23'sd0;
            accumulator   <= 64'sd0;
            logit_result  <= 32'sd0;
            busy          <= 1'b0;
            done          <= 1'b0;
            error         <= 1'b0;
        end else begin
            done <= 1'b0;

            case (state)
                ST_IDLE: begin
                    busy <= 1'b0;
                    if (start && !error) begin
                        class_index   <= 3'd0;
                        feature_index <= 5'd0;
                        product_reg   <= 23'sd0;
                        accumulator   <= 64'sd0;
                        logit_result  <= 32'sd0;
                        busy          <= 1'b1;
                        state         <= ST_BIAS_REQ;
                    end
                end

                ST_BIAS_REQ: begin
                    state <= ST_BIAS_LOAD;
                end

                ST_BIAS_LOAD: begin
                    accumulator   <= bias_ext;
                    feature_index <= 5'd0;
                    state         <= ST_FEATURE_REQ;
                end

                ST_FEATURE_REQ: begin
                    state <= ST_MUL;
                end

                ST_MUL: begin
                    product_reg <= product_comb;
                    state       <= ST_MAC;
                end

                ST_MAC: begin
                    if (feature_index == 5'd23) begin
                        if (!sum_fits_int32) begin
                            error <= 1'b1;
                            busy  <= 1'b0;
                            state <= ST_IDLE;
                        end else begin
                            logit_result <= sum_next[31:0];
                            state        <= ST_WRITE;
                        end
                    end else begin
                        accumulator   <= sum_next;
                        feature_index <= feature_index + 1'b1;
                        state         <= ST_FEATURE_REQ;
                    end
                end

                ST_WRITE: begin
                    if (class_index == 3'd6) begin
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end else begin
                        class_index <= class_index + 1'b1;
                        state       <= ST_BIAS_REQ;
                    end
                end

                default: begin
                    state <= ST_IDLE;
                    busy  <= 1'b0;
                    error <= 1'b1;
                end
            endcase
        end
    end

endmodule
