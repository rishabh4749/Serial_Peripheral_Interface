`timescale 1ns/1ps
module SPI_Loopback #(
    parameter system_clk_frequency = 50_000_000,
    parameter spi_clk_frequency    = 5_000_000,
    parameter data_width           = 8,
    parameter CPOL                 = 0,
    parameter CPHA                 = 0
)(
    input                   clk,
    input                   rst_n,
    input  [data_width-1:0] data_master_in,
    input  [data_width-1:0] data_slave_in,
    input                   start_master,
    output                  finish_master,
    output [data_width-1:0] data_master_out,
    output [data_width-1:0] data_slave_out,
    output                  data_valid_slave
);
    wire MISO, MOSI, chip_select, spi_clk;

    SPI_Master #(
        .system_clk_frequency(system_clk_frequency),
        .spi_clk_frequency(spi_clk_frequency),
        .data_width(data_width), .CPOL(CPOL), .CPHA(CPHA)
    ) u_master (
        .clk(clk), .rst_n(rst_n), .data_in(data_master_in),
        .start(start_master), .MISO(MISO), .spi_clk(spi_clk),
        .chip_select(chip_select), .MOSI(MOSI),
        .finish(finish_master), .data_out(data_master_out)
    );

    SPI_Slave #(
        .data_width(data_width), .CPOL(CPOL), .CPHA(CPHA)
    ) u_slave (
        .clk(clk), .rst_n(rst_n), .data_in(data_slave_in),
        .spi_clk(spi_clk), .chip_select(chip_select), .MOSI(MOSI),
        .MISO(MISO), .data_valid(data_valid_slave), .data_out(data_slave_out)
    );
endmodule
