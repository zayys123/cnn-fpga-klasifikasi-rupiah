module cnn_avalon_ip (
    input  wire        clk,
    input  wire        reset_n,
    input  wire [2:0]  address,
    input  wire        chipselect,
    input  wire        read,
    input  wire        write,
    input  wire [31:0] writedata,
    output reg  [31:0] readdata,
    output wire [9:0]  led_out
);

    reg         start_pulse;
    reg         img_wr_en;
    reg  [11:0] img_wr_addr_reg;
    reg  [7:0]  img_wr_data_reg;
    reg  [2:0]  logit_rd_addr_reg;
    reg         done_latch;

    wire signed [31:0] logit_rd_data;
    wire        [2:0]  predicted_class;
    wire               busy;
    wire               done;
    wire               error;
    wire               saturated;
    wire        [31:0] cycle_count;

    assign led_out = {busy, done_latch, error, 4'b0000, predicted_class};

    cnn_inference_top u_cnn (
        .clk(clk),
        .rst_n(reset_n),
        .start(start_pulse),
        .img_wr_en(img_wr_en),
        .img_wr_addr(img_wr_addr_reg),
        .img_wr_data(img_wr_data_reg),
        .logit_rd_addr(logit_rd_addr_reg),
        .logit_rd_data(logit_rd_data),
        .predicted_class(predicted_class),
        .busy(busy),
        .done(done),
        .error(error),
        .saturated(saturated),
        .cycle_count(cycle_count)
    );

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            start_pulse       <= 1'b0;
            img_wr_en         <= 1'b0;
            img_wr_addr_reg   <= 12'd0;
            img_wr_data_reg   <= 8'd0;
            logit_rd_addr_reg <= 3'd0;
            done_latch        <= 1'b0;
            readdata          <= 32'd0;
        end else begin
            start_pulse <= 1'b0;
            img_wr_en   <= 1'b0;

            if (img_wr_en)
                img_wr_addr_reg <= img_wr_addr_reg + 12'd1;

            if (done)
                done_latch <= 1'b1;

            if (chipselect && write) begin
                case (address)
                    3'd0: begin
                        if (writedata[0] && !busy) begin
                            start_pulse <= 1'b1;
                            done_latch  <= 1'b0;
                        end
                    end
                    3'd2: img_wr_addr_reg <= writedata[11:0];
                    3'd3: begin
                        if (!busy) begin
                            img_wr_en       <= 1'b1;
                            img_wr_data_reg <= writedata[7:0];
                        end
                    end
                    3'd6: logit_rd_addr_reg <= writedata[2:0];
                    default: begin end
                endcase
            end

            if (chipselect && read) begin
                case (address)
                    3'd1:    readdata <= {25'd0, predicted_class, saturated, error, done_latch, busy};
                    3'd2:    readdata <= {20'd0, img_wr_addr_reg};
                    3'd4:    readdata <= cycle_count;
                    3'd5:    readdata <= {29'd0, predicted_class};
                    3'd6:    readdata <= {29'd0, logit_rd_addr_reg};
                    3'd7:    readdata <= logit_rd_data;
                    default: readdata <= 32'd0;
                endcase
            end else begin
                readdata <= 32'd0;
            end
        end
    end

endmodule
