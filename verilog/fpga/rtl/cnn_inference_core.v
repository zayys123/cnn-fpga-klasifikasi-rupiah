module cnn_inference_core (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               start,

    input  wire               img_wr_en,
    input  wire        [11:0] img_wr_addr,
    input  wire        [7:0]  img_wr_data,

    output wire        [7:0]  conv1_weight_addr,
    input  wire signed [7:0]  conv1_weight_data,
    output wire        [2:0]  conv1_param_addr,
    input  wire signed [31:0] conv1_bias_data,
    input  wire        [31:0] conv1_multiplier_data,
    input  wire signed [7:0]  conv1_shift_data,

    output wire        [10:0] conv2_weight_addr,
    input  wire signed [7:0]  conv2_weight_data,
    output wire        [3:0]  conv2_param_addr,
    input  wire signed [31:0] conv2_bias_data,
    input  wire        [31:0] conv2_multiplier_data,
    input  wire signed [7:0]  conv2_shift_data,

    output wire        [11:0] conv3_weight_addr,
    input  wire signed [7:0]  conv3_weight_data,
    output wire        [4:0]  conv3_param_addr,
    input  wire signed [31:0] conv3_bias_data,
    input  wire        [31:0] conv3_multiplier_data,
    input  wire signed [7:0]  conv3_shift_data,

    output wire        [7:0]  fc_weight_addr,
    input  wire signed [7:0]  fc_weight_data,
    output wire        [2:0]  fc_bias_addr,
    input  wire signed [31:0] fc_bias_data,

    input  wire        [2:0]  logit_rd_addr,
    output reg  signed [31:0] logit_rd_data,
    output reg         [2:0]  predicted_class,

    output reg                busy,
    output reg                done,
    output reg                error,
    output reg                saturated,
    output reg         [31:0] cycle_count
);

    localparam [2:0] ST_IDLE  = 3'd0;
    localparam [2:0] ST_CONV1 = 3'd1;
    localparam [2:0] ST_POOL1 = 3'd2;
    localparam [2:0] ST_CONV2 = 3'd3;
    localparam [2:0] ST_POOL2 = 3'd4;
    localparam [2:0] ST_CONV3 = 3'd5;
    localparam [2:0] ST_GAP   = 3'd6;
    localparam [2:0] ST_FC    = 3'd7;

    reg [2:0] state;

    reg c1_start;
    reg p1_start;
    reg c2_start;
    reg p2_start;
    reg c3_start;
    reg gap_start;
    reg fc_start;

    wire [11:0] c1_in_addr;
    wire        c1_out_we;
    wire [12:0] c1_out_addr;
    wire [7:0]  c1_out_data;
    wire        c1_done, c1_error, c1_sat;

    wire [12:0] p1_in_addr;
    wire        p1_out_we;
    wire [10:0] p1_out_addr;
    wire [7:0]  p1_out_data;
    wire        p1_done, p1_error;

    wire [10:0] c2_in_addr;
    wire        c2_out_we;
    wire [11:0] c2_out_addr;
    wire [7:0]  c2_out_data;
    wire        c2_done, c2_error, c2_sat;

    wire [12:0] p2_in_addr;
    wire        p2_out_we;
    wire [10:0] p2_out_addr;
    wire [7:0]  p2_out_data;
    wire        p2_done, p2_error;

    wire [9:0]  c3_in_addr;
    wire        c3_out_we;
    wire [10:0] c3_out_addr;
    wire [7:0]  c3_out_data;
    wire        c3_done, c3_error, c3_sat;

    wire [10:0] gap_in_addr;
    wire        gap_out_we;
    wire [4:0]  gap_out_addr;
    wire [13:0] gap_out_data;
    wire        gap_done, gap_error;

    wire [4:0]         fc_in_addr;
    wire               fc_out_we;
    wire [2:0]         fc_out_addr;
    wire signed [31:0] fc_out_data;
    wire               fc_done, fc_error;

    (* ramstyle = "M10K" *) reg [7:0] input_ram [0:3071];
    reg [7:0] input_ram_rdata;
    wire        input_ram_we   = (!busy) && img_wr_en && (img_wr_addr < 12'd3072);
    wire [11:0] input_ram_addr = input_ram_we ? img_wr_addr : c1_in_addr;

    always @(posedge clk) begin
        if (input_ram_we)
            input_ram[input_ram_addr] <= img_wr_data;
        input_ram_rdata <= input_ram[input_ram_addr];
    end

    (* ramstyle = "M10K" *) reg [7:0] fmap_a_ram [0:8191];
    reg [7:0] fmap_a_rdata;
    wire        fmap_a_we    = (state == ST_CONV1) ? c1_out_we :
                               (state == ST_CONV2) ? c2_out_we :
                               (state == ST_CONV3) ? c3_out_we : 1'b0;
    wire [12:0] fmap_a_waddr = (state == ST_CONV1) ? c1_out_addr :
                               (state == ST_CONV2) ? {1'b0, c2_out_addr} :
                               {2'b00, c3_out_addr};
    wire [7:0]  fmap_a_wdata = (state == ST_CONV1) ? c1_out_data :
                               (state == ST_CONV2) ? c2_out_data :
                               c3_out_data;
    wire [12:0] fmap_a_raddr = (state == ST_POOL1) ? p1_in_addr :
                               (state == ST_POOL2) ? p2_in_addr :
                               {2'b00, gap_in_addr};
    wire [12:0] fmap_a_addr  = fmap_a_we ? fmap_a_waddr : fmap_a_raddr;

    always @(posedge clk) begin
        if (fmap_a_we)
            fmap_a_ram[fmap_a_addr] <= fmap_a_wdata;
        fmap_a_rdata <= fmap_a_ram[fmap_a_addr];
    end

    (* ramstyle = "M10K" *) reg [7:0] fmap_b_ram [0:2047];
    reg [7:0] fmap_b_rdata;
    wire        fmap_b_we    = (state == ST_POOL1) ? p1_out_we :
                               (state == ST_POOL2) ? p2_out_we : 1'b0;
    wire [10:0] fmap_b_waddr = (state == ST_POOL1) ? p1_out_addr : p2_out_addr;
    wire [7:0]  fmap_b_wdata = (state == ST_POOL1) ? p1_out_data : p2_out_data;
    wire [10:0] fmap_b_raddr = (state == ST_CONV2) ? c2_in_addr : {1'b0, c3_in_addr};
    wire [10:0] fmap_b_addr  = fmap_b_we ? fmap_b_waddr : fmap_b_raddr;

    always @(posedge clk) begin
        if (fmap_b_we)
            fmap_b_ram[fmap_b_addr] <= fmap_b_wdata;
        fmap_b_rdata <= fmap_b_ram[fmap_b_addr];
    end

    reg [13:0] gap_ram [0:31];
    reg [13:0] gap_ram_rdata;
    wire       gap_ram_we   = (state == ST_GAP) && gap_out_we;
    wire [4:0] gap_ram_addr = gap_ram_we ? gap_out_addr : fc_in_addr;

    always @(posedge clk) begin
        if (gap_ram_we)
            gap_ram[gap_ram_addr] <= gap_out_data;
        gap_ram_rdata <= gap_ram[gap_ram_addr];
    end

    reg signed [31:0] logits [0:6];
    reg signed [31:0] best_logit;

    always @(posedge clk) begin
        if (logit_rd_addr < 3'd7)
            logit_rd_data <= logits[logit_rd_addr];
        else
            logit_rd_data <= 32'sd0;
    end

    conv1_engine u_conv1 (
        .clk(clk),
        .rst_n(rst_n),
        .start(c1_start),
        .input_rd_en(),
        .input_rd_addr(c1_in_addr),
        .input_rd_data(input_ram_rdata),
        .weight_rd_en(),
        .weight_rd_addr(conv1_weight_addr),
        .weight_rd_data(conv1_weight_data),
        .param_rd_en(),
        .param_rd_addr(conv1_param_addr),
        .bias_rd_data(conv1_bias_data),
        .multiplier_rd_data(conv1_multiplier_data),
        .shift_rd_data(conv1_shift_data),
        .output_wr_en(c1_out_we),
        .output_wr_addr(c1_out_addr),
        .output_wr_data(c1_out_data),
        .busy(),
        .done(c1_done),
        .error(c1_error),
        .saturated(c1_sat)
    );

    maxpool_engine #(
        .INPUT_WIDTH(32),
        .NUM_CHANNELS(8)
    ) u_pool1 (
        .clk(clk),
        .rst_n(rst_n),
        .start(p1_start),
        .input_rd_en(),
        .input_rd_addr(p1_in_addr),
        .input_rd_data(fmap_a_rdata),
        .output_wr_en(p1_out_we),
        .output_wr_addr(p1_out_addr),
        .output_wr_data(p1_out_data),
        .busy(),
        .done(p1_done),
        .error(p1_error)
    );

    conv2_engine u_conv2 (
        .clk(clk),
        .rst_n(rst_n),
        .start(c2_start),
        .input_rd_en(),
        .input_rd_addr(c2_in_addr),
        .input_rd_data(fmap_b_rdata),
        .weight_rd_en(),
        .weight_rd_addr(conv2_weight_addr),
        .weight_rd_data(conv2_weight_data),
        .param_rd_en(),
        .param_rd_addr(conv2_param_addr),
        .bias_rd_data(conv2_bias_data),
        .multiplier_rd_data(conv2_multiplier_data),
        .shift_rd_data(conv2_shift_data),
        .output_wr_en(c2_out_we),
        .output_wr_addr(c2_out_addr),
        .output_wr_data(c2_out_data),
        .busy(),
        .done(c2_done),
        .error(c2_error),
        .saturated(c2_sat)
    );

    maxpool_engine #(
        .INPUT_WIDTH(16),
        .NUM_CHANNELS(16)
    ) u_pool2 (
        .clk(clk),
        .rst_n(rst_n),
        .start(p2_start),
        .input_rd_en(),
        .input_rd_addr(p2_in_addr),
        .input_rd_data(fmap_a_rdata),
        .output_wr_en(p2_out_we),
        .output_wr_addr(p2_out_addr),
        .output_wr_data(p2_out_data),
        .busy(),
        .done(p2_done),
        .error(p2_error)
    );

    conv3_engine u_conv3 (
        .clk(clk),
        .rst_n(rst_n),
        .start(c3_start),
        .input_rd_en(),
        .input_rd_addr(c3_in_addr),
        .input_rd_data(fmap_b_rdata),
        .weight_rd_en(),
        .weight_rd_addr(conv3_weight_addr),
        .weight_rd_data(conv3_weight_data),
        .param_rd_en(),
        .param_rd_addr(conv3_param_addr),
        .bias_rd_data(conv3_bias_data),
        .multiplier_rd_data(conv3_multiplier_data),
        .shift_rd_data(conv3_shift_data),
        .output_wr_en(c3_out_we),
        .output_wr_addr(c3_out_addr),
        .output_wr_data(c3_out_data),
        .busy(),
        .done(c3_done),
        .error(c3_error),
        .saturated(c3_sat)
    );

    gap_engine u_gap (
        .clk(clk),
        .rst_n(rst_n),
        .start(gap_start),
        .input_rd_en(),
        .input_rd_addr(gap_in_addr),
        .input_rd_data(fmap_a_rdata),
        .output_wr_en(gap_out_we),
        .output_wr_addr(gap_out_addr),
        .output_wr_data(gap_out_data),
        .busy(),
        .done(gap_done),
        .error(gap_error)
    );

    fc_engine u_fc (
        .clk(clk),
        .rst_n(rst_n),
        .start(fc_start),
        .input_rd_en(),
        .input_rd_addr(fc_in_addr),
        .input_rd_data(gap_ram_rdata),
        .weight_rd_en(),
        .weight_rd_addr(fc_weight_addr),
        .weight_rd_data(fc_weight_data),
        .bias_rd_en(),
        .bias_rd_addr(fc_bias_addr),
        .bias_rd_data(fc_bias_data),
        .output_wr_en(fc_out_we),
        .output_wr_addr(fc_out_addr),
        .output_wr_data(fc_out_data),
        .busy(),
        .done(fc_done),
        .error(fc_error)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state           <= ST_IDLE;
            c1_start        <= 1'b0;
            p1_start        <= 1'b0;
            c2_start        <= 1'b0;
            p2_start        <= 1'b0;
            c3_start        <= 1'b0;
            gap_start       <= 1'b0;
            fc_start        <= 1'b0;
            busy            <= 1'b0;
            done            <= 1'b0;
            error           <= 1'b0;
            saturated       <= 1'b0;
            cycle_count     <= 32'd0;
            predicted_class <= 3'd0;
            best_logit      <= 32'sd0;
        end else begin
            c1_start  <= 1'b0;
            p1_start  <= 1'b0;
            c2_start  <= 1'b0;
            p2_start  <= 1'b0;
            c3_start  <= 1'b0;
            gap_start <= 1'b0;
            fc_start  <= 1'b0;
            done      <= 1'b0;

            if (busy)
                cycle_count <= cycle_count + 32'd1;

            if (state == ST_FC && fc_out_we && (fc_out_addr < 3'd7)) begin
                logits[fc_out_addr] <= fc_out_data;
                if (fc_out_addr == 3'd0) begin
                    best_logit      <= fc_out_data;
                    predicted_class <= 3'd0;
                end else if (fc_out_data > best_logit) begin
                    best_logit      <= fc_out_data;
                    predicted_class <= fc_out_addr;
                end
            end

            case (state)
                ST_IDLE: begin
                    if (start) begin
                        busy        <= 1'b1;
                        error       <= 1'b0;
                        saturated   <= 1'b0;
                        cycle_count <= 32'd0;
                        c1_start    <= 1'b1;
                        state       <= ST_CONV1;
                    end
                end

                ST_CONV1: begin
                    if (c1_sat)
                        saturated <= 1'b1;
                    if (c1_error) begin
                        error <= 1'b1;
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end else if (c1_done) begin
                        p1_start <= 1'b1;
                        state    <= ST_POOL1;
                    end
                end

                ST_POOL1: begin
                    if (p1_error) begin
                        error <= 1'b1;
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end else if (p1_done) begin
                        c2_start <= 1'b1;
                        state    <= ST_CONV2;
                    end
                end

                ST_CONV2: begin
                    if (c2_sat)
                        saturated <= 1'b1;
                    if (c2_error) begin
                        error <= 1'b1;
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end else if (c2_done) begin
                        p2_start <= 1'b1;
                        state    <= ST_POOL2;
                    end
                end

                ST_POOL2: begin
                    if (p2_error) begin
                        error <= 1'b1;
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end else if (p2_done) begin
                        c3_start <= 1'b1;
                        state    <= ST_CONV3;
                    end
                end

                ST_CONV3: begin
                    if (c3_sat)
                        saturated <= 1'b1;
                    if (c3_error) begin
                        error <= 1'b1;
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end else if (c3_done) begin
                        gap_start <= 1'b1;
                        state     <= ST_GAP;
                    end
                end

                ST_GAP: begin
                    if (gap_error) begin
                        error <= 1'b1;
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end else if (gap_done) begin
                        fc_start <= 1'b1;
                        state    <= ST_FC;
                    end
                end

                ST_FC: begin
                    if (fc_error) begin
                        error <= 1'b1;
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end else if (fc_done) begin
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end
                end

                default: begin
                    error <= 1'b1;
                    busy  <= 1'b0;
                    done  <= 1'b1;
                    state <= ST_IDLE;
                end
            endcase
        end
    end

endmodule
