`timescale 1ns/1ps
module SPI_Master #(
    parameter system_clk_frequency = 50_000_000,
    parameter spi_clk_frequency    = 5_000_000,
    parameter data_width           = 8,
    parameter CPOL                 = 0,
    parameter CPHA                 = 0
)(
    input                       clk,
    input                       rst_n,
    input      [data_width-1:0] data_in,
    input                       start,
    input                       MISO,
    output reg                  spi_clk,
    output reg                  chip_select,
    output                      MOSI,
    output reg                  finish,
    output reg [data_width-1:0] data_out
);
    // System clocks per HALF SPI period (keep this 4 or more)
    localparam half_count  = system_clk_frequency / (2 * spi_clk_frequency);
    localparam count_width = $clog2(half_count + 1);
    localparam bit_width   = $clog2(data_width + 1);

    localparam IDLE = 2'd0, SHIFT = 2'd1, DONE = 2'd2;

    reg [1:0]             state;
    reg [count_width-1:0] clk_cnt;
    reg [bit_width-1:0]   bit_cnt;     // completed SPI clock cycles
    reg [data_width-1:0]  tx_reg;
    reg                   sclk_a, sclk_b;

    wire rise     = sclk_a & ~sclk_b;
    wire fall     = ~sclk_a & sclk_b;
    wire leading  = CPOL ? fall : rise;
    wire trailing = CPOL ? rise : fall;
    wire sample_en = CPHA ? trailing : leading;
    // CPHA=1: the MSB is already on the line, so skip the first leading edge
    wire shift_en  = CPHA ? (leading && bit_cnt != 0) : trailing;

    assign MOSI = tx_reg[data_width-1];

    // SPI clock generator
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            clk_cnt <= 0;
            spi_clk <= CPOL;
        end else if (state != SHIFT || (trailing && bit_cnt == data_width-1)) begin
            clk_cnt <= 0;
            spi_clk <= CPOL;
        end else if (clk_cnt == half_count - 1) begin
            clk_cnt <= 0;
            spi_clk <= ~spi_clk;
        end else begin
            clk_cnt <= clk_cnt + 1'b1;
        end
    end

    // Edge detector (runs all the time, so no edge can get stuck)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sclk_a <= CPOL;
            sclk_b <= CPOL;
        end else begin
            sclk_a <= spi_clk;
            sclk_b <= sclk_a;
        end
    end

    // Control FSM and data path
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= IDLE;
            chip_select <= 1'b1;
            finish      <= 1'b0;
            bit_cnt     <= 0;
            tx_reg      <= 0;
            data_out    <= 0;
        end else begin
            finish <= 1'b0;
            case (state)
                IDLE: if (start) begin
                    state       <= SHIFT;
                    chip_select <= 1'b0;
                    tx_reg      <= data_in;
                    bit_cnt     <= 0;
                end
                SHIFT: begin
                    if (sample_en) data_out <= {data_out[data_width-2:0], MISO};
                    if (shift_en)  tx_reg   <= {tx_reg[data_width-2:0], 1'b0};
                    if (trailing) begin
                        bit_cnt <= bit_cnt + 1'b1;
                        if (bit_cnt == data_width-1) state <= DONE;
                    end
                end
                DONE: begin
                    state       <= IDLE;
                    chip_select <= 1'b1;
                    finish      <= 1'b1;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
