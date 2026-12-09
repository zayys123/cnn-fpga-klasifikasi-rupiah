`timescale 1ns/1ps

module tb_cnn_inference_e2e;

    parameter integer NUM_IMAGES = 14;
    localparam integer IMG_SIZE  = 3072;
    localparam integer MAX_CYCLES = 10000000;

    reg                clk;
    reg                rst_n;
    reg                start;
    reg                img_wr_en;
    reg         [11:0] img_wr_addr;
    reg         [7:0]  img_wr_data;
    reg         [2:0]  logit_rd_addr;

    wire signed [31:0] logit_rd_data;
    wire        [2:0]  predicted_class;
    wire               busy;
    wire               done;
    wire               error;
    wire               saturated;
    wire        [31:0] cycle_count;

    reg [7:0]         img_buf [0:IMG_SIZE-1];
    reg signed [31:0] exp_logits [0:6];
    reg [8*256-1:0]   input_path;
    reg [8*256-1:0]   logits_path;
    reg [8*256-1:0]   class_path;

    integer img;
    integer i;
    integer c;
    integer fd;
    integer rc;
    integer exp_cls;
    integer wait_cnt;
    integer logit_mismatches;
    integer class_mismatches;
    integer error_images;
    integer img_fail;

    cnn_inference_top dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .img_wr_en(img_wr_en),
        .img_wr_addr(img_wr_addr),
        .img_wr_data(img_wr_data),
        .logit_rd_addr(logit_rd_addr),
        .logit_rd_data(logit_rd_data),
        .predicted_class(predicted_class),
        .busy(busy),
        .done(done),
        .error(error),
        .saturated(saturated),
        .cycle_count(cycle_count)
    );

    always #10 clk = ~clk;

    initial begin
        clk              = 1'b0;
        rst_n            = 1'b0;
        start            = 1'b0;
        img_wr_en        = 1'b0;
        img_wr_addr      = 12'd0;
        img_wr_data      = 8'd0;
        logit_rd_addr    = 3'd0;
        logit_mismatches = 0;
        class_mismatches = 0;
        error_images     = 0;

        repeat (5) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);

        for (img = 0; img < NUM_IMAGES; img = img + 1) begin
            $sformat(input_path,  "../../../artifacts/ptq_int8_32x32_20261127_run1/golden_vectors/input_%0d%0d%0d.mem", (img/100)%10, (img/10)%10, img%10);
            $sformat(logits_path, "../../../artifacts/ptq_int8_32x32_20261127_run1/golden_vectors/expected_logits_%0d%0d%0d.mem", (img/100)%10, (img/10)%10, img%10);
            $sformat(class_path,  "../../../artifacts/ptq_int8_32x32_20261127_run1/golden_vectors/expected_class_%0d%0d%0d.txt", (img/100)%10, (img/10)%10, img%10);

            $readmemh(input_path, img_buf);
            $readmemh(logits_path, exp_logits);

            fd = $fopen(class_path, "r");
            if (fd == 0) begin
                $display("ERROR: failed to open %0s", class_path);
                $finish;
            end
            rc = $fscanf(fd, "%d", exp_cls);
            $fclose(fd);

            for (i = 0; i < IMG_SIZE; i = i + 1) begin
                @(negedge clk);
                img_wr_en   = 1'b1;
                img_wr_addr = i[11:0];
                img_wr_data = img_buf[i];
            end
            @(negedge clk);
            img_wr_en = 1'b0;

            @(negedge clk);
            start = 1'b1;
            @(negedge clk);
            start = 1'b0;

            wait_cnt = 0;
            while (!done && wait_cnt < MAX_CYCLES) begin
                @(posedge clk);
                wait_cnt = wait_cnt + 1;
            end

            img_fail = 0;
            if (!done || error) begin
                $display("IMG %02d: FAIL (done=%0b error=%0b wait=%0d)", img, done, error, wait_cnt);
                error_images = error_images + 1;
                img_fail = 1;
            end else begin
                for (c = 0; c < 7; c = c + 1) begin
                    @(negedge clk);
                    logit_rd_addr = c[2:0];
                    @(posedge clk);
                    #1;
                    if (logit_rd_data !== exp_logits[c]) begin
                        $display("  IMG %02d LOGIT[%0d] MISMATCH: got=%0d (0x%08h) exp=%0d (0x%08h)",
                            img, c, logit_rd_data, logit_rd_data, exp_logits[c], exp_logits[c]);
                        logit_mismatches = logit_mismatches + 1;
                        img_fail = 1;
                    end
                end

                if (predicted_class !== exp_cls[2:0]) begin
                    $display("  IMG %02d CLASS MISMATCH: got=%0d exp=%0d", img, predicted_class, exp_cls);
                    class_mismatches = class_mismatches + 1;
                    img_fail = 1;
                end

                if (!img_fail)
                    $display("IMG %02d: PASS | class=%0d (exp=%0d) | cycles=%0d | sat=%0b",
                        img, predicted_class, exp_cls, cycle_count, saturated);
            end
        end

        $display("========================================");
        $display("E2E SUMMARY (%0d images)", NUM_IMAGES);
        $display("Logit mismatches : %0d", logit_mismatches);
        $display("Class mismatches : %0d", class_mismatches);
        $display("Error images     : %0d", error_images);
        if (logit_mismatches == 0 && class_mismatches == 0 && error_images == 0)
            $display("E2E CNN VERIFICATION PASS");
        else
            $display("E2E CNN VERIFICATION FAIL");
        $display("========================================");
        $finish;
    end

endmodule
