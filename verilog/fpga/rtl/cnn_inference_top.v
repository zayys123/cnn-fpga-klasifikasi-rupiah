module cnn_inference_top (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               start,

    input  wire               img_wr_en,
    input  wire        [11:0] img_wr_addr,
    input  wire        [7:0]  img_wr_data,

    input  wire        [2:0]  logit_rd_addr,
    output wire signed [31:0] logit_rd_data,
    output wire        [2:0]  predicted_class,

    output wire               busy,
    output wire               done,
    output wire               error,
    output wire               saturated,
    output wire        [31:0] cycle_count
);

    wire        [7:0]  conv1_weight_addr;
    wire signed [7:0]  conv1_weight_data;
    wire        [2:0]  conv1_param_addr;
    wire signed [31:0] conv1_bias_data;
    wire        [31:0] conv1_multiplier_data;
    wire signed [7:0]  conv1_shift_data;

    wire        [10:0] conv2_weight_addr;
    wire signed [7:0]  conv2_weight_data;
    wire        [3:0]  conv2_param_addr;
    wire signed [31:0] conv2_bias_data;
    wire        [31:0] conv2_multiplier_data;
    wire signed [7:0]  conv2_shift_data;

    wire        [11:0] conv3_weight_addr;
    wire signed [7:0]  conv3_weight_data;
    wire        [4:0]  conv3_param_addr;
    wire signed [31:0] conv3_bias_data;
    wire        [31:0] conv3_multiplier_data;
    wire signed [7:0]  conv3_shift_data;

    wire        [7:0]  fc_weight_addr;
    wire signed [7:0]  fc_weight_data;
    wire        [2:0]  fc_bias_addr;
    wire signed [31:0] fc_bias_data;

    cnn_rom_bank u_rom_bank (
        .clk(clk),
        .conv1_weight_addr(conv1_weight_addr),
        .conv1_weight_data(conv1_weight_data),
        .conv1_param_addr(conv1_param_addr),
        .conv1_bias_data(conv1_bias_data),
        .conv1_multiplier_data(conv1_multiplier_data),
        .conv1_shift_data(conv1_shift_data),
        .conv2_weight_addr(conv2_weight_addr),
        .conv2_weight_data(conv2_weight_data),
        .conv2_param_addr(conv2_param_addr),
        .conv2_bias_data(conv2_bias_data),
        .conv2_multiplier_data(conv2_multiplier_data),
        .conv2_shift_data(conv2_shift_data),
        .conv3_weight_addr(conv3_weight_addr),
        .conv3_weight_data(conv3_weight_data),
        .conv3_param_addr(conv3_param_addr),
        .conv3_bias_data(conv3_bias_data),
        .conv3_multiplier_data(conv3_multiplier_data),
        .conv3_shift_data(conv3_shift_data),
        .fc_weight_addr(fc_weight_addr),
        .fc_weight_data(fc_weight_data),
        .fc_bias_addr(fc_bias_addr),
        .fc_bias_data(fc_bias_data)
    );

    cnn_inference_core u_core (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .img_wr_en(img_wr_en),
        .img_wr_addr(img_wr_addr),
        .img_wr_data(img_wr_data),
        .conv1_weight_addr(conv1_weight_addr),
        .conv1_weight_data(conv1_weight_data),
        .conv1_param_addr(conv1_param_addr),
        .conv1_bias_data(conv1_bias_data),
        .conv1_multiplier_data(conv1_multiplier_data),
        .conv1_shift_data(conv1_shift_data),
        .conv2_weight_addr(conv2_weight_addr),
        .conv2_weight_data(conv2_weight_data),
        .conv2_param_addr(conv2_param_addr),
        .conv2_bias_data(conv2_bias_data),
        .conv2_multiplier_data(conv2_multiplier_data),
        .conv2_shift_data(conv2_shift_data),
        .conv3_weight_addr(conv3_weight_addr),
        .conv3_weight_data(conv3_weight_data),
        .conv3_param_addr(conv3_param_addr),
        .conv3_bias_data(conv3_bias_data),
        .conv3_multiplier_data(conv3_multiplier_data),
        .conv3_shift_data(conv3_shift_data),
        .fc_weight_addr(fc_weight_addr),
        .fc_weight_data(fc_weight_data),
        .fc_bias_addr(fc_bias_addr),
        .fc_bias_data(fc_bias_data),
        .logit_rd_addr(logit_rd_addr),
        .logit_rd_data(logit_rd_data),
        .predicted_class(predicted_class),
        .busy(busy),
        .done(done),
        .error(error),
        .saturated(saturated),
        .cycle_count(cycle_count)
    );

endmodule
