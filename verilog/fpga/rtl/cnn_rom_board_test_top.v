
module cnn_rom_board_test_top (
    input  wire        CLOCK_50,
    input  wire [9:0]  SW,
    input  wire [3:0]  KEY,

    output wire [9:0]  LEDR,

    output wire [6:0]  HEX0,
    output wire [6:0]  HEX1,
    output wire [6:0]  HEX2,
    output wire [6:0]  HEX3,
    output wire [6:0]  HEX4,
    output wire [6:0]  HEX5
);

    // =========================================
    // ROM CONTROL
    // =========================================

    reg [9:0] sw_meta;
    reg [9:0] sw_sync;

    wire [3:0] rom_select;
    wire [11:0] rom_addr;

    reg [5:0] addr_page;

    wire [31:0] rom_data;

    assign rom_select = sw_sync[9:6];
    assign rom_addr = {addr_page, sw_sync[5:0]};


    // =========================================
    // KEY SYNCHRONIZER
    // =========================================

    reg [3:0] key_meta;
    reg [3:0] key_sync;
    reg [3:0] key_prev;

    wire key0_press = key_prev[0] & ~key_sync[0];
    wire key1_press = key_prev[1] & ~key_sync[1];
    wire key2_press = key_prev[2] & ~key_sync[2];
    wire key3_press = key_prev[3] & ~key_sync[3];

    reg display_addr;


    // =========================================
    // ROM ADDRESS VALIDATION
    // =========================================

    reg [12:0] selected_depth;
    reg rom_valid_d;

    always @(*) begin

        case (rom_select)

            4'd0:  selected_depth = 13'd216;
            4'd1:  selected_depth = 13'd8;
            4'd2:  selected_depth = 13'd8;
            4'd3:  selected_depth = 13'd8;

            4'd4:  selected_depth = 13'd1152;
            4'd5:  selected_depth = 13'd16;
            4'd6:  selected_depth = 13'd16;
            4'd7:  selected_depth = 13'd16;

            4'd8:  selected_depth = 13'd3456;
            4'd9:  selected_depth = 13'd24;
            4'd10: selected_depth = 13'd24;
            4'd11: selected_depth = 13'd24;

            4'd12: selected_depth = 13'd168;
            4'd13: selected_depth = 13'd7;

            default: selected_depth = 13'd0;

        endcase

    end


    // =========================================
    // INITIAL STATE
    // =========================================

    initial begin

        addr_page    = 6'd0;
        display_addr = 1'b0;

        sw_meta = 10'd0;
        sw_sync = 10'd0;

        key_meta = 4'b1111;
        key_sync = 4'b1111;
        key_prev = 4'b1111;

        rom_valid_d = 1'b0;

    end


    // =========================================
    // INPUT SYNCHRONIZATION
    // =========================================

    always @(posedge CLOCK_50) begin

        // Synchronize switches
        sw_meta <= SW;
        sw_sync <= sw_meta;

        // Synchronize push buttons
        key_meta <= KEY;
        key_sync <= key_meta;
        key_prev <= key_sync;

        // Align validity with synchronous ROM output
        rom_valid_d <= (rom_addr < selected_depth);

    end


    // =========================================
    // ADDRESS PAGE CONTROL
    // =========================================

    always @(posedge CLOCK_50) begin

        if (key2_press) begin

            addr_page <= 6'd0;
            display_addr <= 1'b0;

        end else begin

            if (key0_press)
                addr_page <= addr_page + 6'd1;

            else if (key1_press)
                addr_page <= addr_page - 6'd1;

            if (key3_press)
                display_addr <= ~display_addr;

        end

    end


    // =========================================
    // ROM TEST TOP
    // =========================================

    cnn_rom_test_top rom_test_inst (

        .clk(CLOCK_50),
        .rom_select(rom_select),
        .rom_addr(rom_addr),
        .rom_data(rom_data)

    );


    // =========================================
    // DISPLAY MULTIPLEXER
    // =========================================

    wire [31:0] display_word;

    assign display_word =
        display_addr
        ? {16'd0, rom_select, rom_addr}
        : (rom_valid_d ? rom_data : 32'hDEADBEEF);


    // =========================================
    // HEX DISPLAY DECODER
    // ACTIVE LOW
    // =========================================

    function [6:0] hex7seg;

        input [3:0] value;

        begin

            case (value)

                4'h0: hex7seg = 7'b1000000;
                4'h1: hex7seg = 7'b1111001;
                4'h2: hex7seg = 7'b0100100;
                4'h3: hex7seg = 7'b0110000;

                4'h4: hex7seg = 7'b0011001;
                4'h5: hex7seg = 7'b0010010;
                4'h6: hex7seg = 7'b0000010;
                4'h7: hex7seg = 7'b1111000;

                4'h8: hex7seg = 7'b0000000;
                4'h9: hex7seg = 7'b0010000;
                4'hA: hex7seg = 7'b0001000;
                4'hB: hex7seg = 7'b0000011;

                4'hC: hex7seg = 7'b1000110;
                4'hD: hex7seg = 7'b0100001;
                4'hE: hex7seg = 7'b0000110;
                4'hF: hex7seg = 7'b0001110;

                default: hex7seg = 7'b1111111;

            endcase

        end

    endfunction


    // =========================================
    // SEVEN SEGMENT OUTPUT
    // =========================================

    assign HEX0 = hex7seg(display_word[3:0]);
    assign HEX1 = hex7seg(display_word[7:4]);
    assign HEX2 = hex7seg(display_word[11:8]);
    assign HEX3 = hex7seg(display_word[15:12]);
    assign HEX4 = hex7seg(display_word[19:16]);
    assign HEX5 = hex7seg(display_word[23:20]);


    // =========================================
    // LED OUTPUT
    // =========================================

    assign LEDR = {
        rom_valid_d,
        display_addr,
        display_word[31:24]
    };

endmodule
