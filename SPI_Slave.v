`timescale 1ns/1ps
module SPI_Slave #(
    parameter data_width = 8,
    parameter CPOL       = 0,
    parameter CPHA       = 0
)(
    input                       clk,
    input                       rst_n,
    input      [data_width-1:0] data_in,
    input                       spi_clk,
    input                       chip_select,
    input                       MOSI,
    output                      MISO,
    output reg                  data_valid,   // one-clk pulse
    output reg [data_width-1:0] data_out
);
    localparam bit_width = $clog2(data_width + 1);

    // Synchronizers: [0],[1] synchronize, [2] is the previous value
    reg [2:0] sclk_s, cs_s;
    reg [1:0] mosi_s;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sclk_s <= CPOL ? 3'b111 : 3'b000;
            cs_s   <= 3'b111;
            mosi_s <= 2'b00;
        end else begin
            sclk_s <= {sclk_s[1:0], spi_clk};
            cs_s   <= {cs_s[1:0], chip_select};
            mosi_s <= {mosi_s[0], MOSI};
        end
    end

    wire selected = ~cs_s[1];
    wire cs_fall  = ~cs_s[1] & cs_s[2];
    wire rise     = sclk_s[1] & ~sclk_s[2];
    wire fall     = ~sclk_s[1] & sclk_s[2];
    wire leading  = CPOL ? fall : rise;
    wire trailing = CPOL ? rise : fall;

    reg [bit_width-1:0]  bit_cnt;
    reg [data_width-1:0] tx_reg, rx_reg;

    wire sample_en = selected & (CPHA ? trailing : leading);
    wire shift_en  = selected & (CPHA ? (leading && bit_cnt != 0) : trailing);

    assign MISO = chip_select ? 1'b0 : tx_reg[data_width-1];  // use 1'bz on a shared bus

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx_reg     <= 0;
            rx_reg     <= 0;
            bit_cnt    <= 0;
            data_out   <= 0;
            data_valid <= 1'b0;
        end else begin
            data_valid <= 1'b0;
            if (cs_fall)       tx_reg <= data_in;
            else if (shift_en) tx_reg <= {tx_reg[data_width-2:0], 1'b0};

            if (!selected) begin
                bit_cnt <= 0;
            end else if (sample_en) begin
                rx_reg <= {rx_reg[data_width-2:0], mosi_s[1]};
                if (bit_cnt == data_width-1) begin
                    bit_cnt    <= 0;
                    data_out   <= {rx_reg[data_width-2:0], mosi_s[1]};
                    data_valid <= 1'b1;
                end else begin
                    bit_cnt <= bit_cnt + 1'b1;
                end
            end
        end
    end
endmodule
