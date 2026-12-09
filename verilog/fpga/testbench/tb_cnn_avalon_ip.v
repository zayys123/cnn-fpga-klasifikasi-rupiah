`timescale 1ns/1ps

module tb_cnn_avalon_ip;

    reg         clk;
    reg         reset_n;
    reg  [2:0]  address;
    reg         chipselect;
    reg         read;
    reg         write;
    reg  [31:0] writedata;
    wire [31:0] readdata;
    wire [9:0]  led_out;

    reg [7:0]         img_buf [0:3071];
    reg signed [31:0] exp_logits [0:6];
    integer i, c, mismatches, status_val, cycles_val, cls_val;
    reg signed [31:0] rd_val;

    cnn_avalon_ip dut (
        .clk(clk),
        .reset_n(reset_n),
        .address(address),
        .chipselect(chipselect),
        .read(read),
        .write(write),
        .writedata(writedata),
        .readdata(readdata),
        .led_out(led_out)
    );

    always #10 clk = ~clk;

    task avalon_write(input [2:0] addr, input [31:0] data);
        begin
            @(negedge clk);
            chipselect = 1'b1;
            write      = 1'b1;
            read       = 1'b0;
            address    = addr;
            writedata  = data;
            @(negedge clk);
            chipselect = 1'b0;
            write      = 1'b0;
        end
    endtask

    task avalon_read(input [2:0] addr, output [31:0] data);
        begin
            @(negedge clk);
            chipselect = 1'b1;
            read       = 1'b1;
            write      = 1'b0;
            address    = addr;
            @(posedge clk);
            #1;
            data = readdata;
            @(negedge clk);
            chipselect = 1'b0;
            read       = 1'b0;
        end
    endtask

    initial begin
        clk = 0; reset_n = 0; address = 0; chipselect = 0; read = 0; write = 0; writedata = 0;
        mismatches = 0;

        $readmemh("../../../artifacts/ptq_int8_32x32_20261127_run1/golden_vectors/input_000.mem", img_buf);
        $readmemh("../../../artifacts/ptq_int8_32x32_20261127_run1/golden_vectors/expected_logits_000.mem", exp_logits);

        repeat (5) @(posedge clk);
        reset_n = 1'b1;
        repeat (2) @(posedge clk);

        avalon_write(3'd2, 32'd0);
        for (i = 0; i < 3072; i = i + 1)
            avalon_write(3'd3, {24'd0, img_buf[i]});

        avalon_write(3'd0, 32'd1);

        status_val = 0;
        while ((status_val & 32'h2) == 0)
            avalon_read(3'd1, status_val);

        avalon_read(3'd4, cycles_val);
        avalon_read(3'd5, cls_val);

        for (c = 0; c < 7; c = c + 1) begin
            avalon_write(3'd6, c);
            repeat (1) @(posedge clk);
            avalon_read(3'd7, rd_val);
            if (rd_val !== exp_logits[c]) begin
                $display("LOGIT[%0d] MISMATCH: got=%0d exp=%0d", c, rd_val, exp_logits[c]);
                mismatches = mismatches + 1;
            end
        end

        $display("STATUS=0x%08h | CLASS=%0d | CYCLES=%0d | LED=0x%03h", status_val, cls_val, cycles_val, led_out);
        if (mismatches == 0 && cls_val == 0)
            $display("AVALON CNN IP VERIFICATION PASS");
        else
            $display("AVALON CNN IP VERIFICATION FAIL (mismatches=%0d)", mismatches);
        $finish;
    end

endmodule
