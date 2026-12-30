`timescale 1ns/1ps
module SPI_Master_tb;
    parameter CPOL = 1, CPHA = 1;

    reg        clk = 0, rst_n = 0, start = 0;
    reg  [7:0] data_in = 0, reply = 0, shifter = 0, captured = 0;
    reg        MISO = 0;
    wire       spi_clk, chip_select, MOSI, finish;
    wire [7:0] data_out;
    integer    errors = 0;

    always #10 clk = ~clk;

    SPI_Master #(.CPOL(CPOL), .CPHA(CPHA)) dut (
        .clk(clk), .rst_n(rst_n), .data_in(data_in), .start(start), .MISO(MISO),
        .spi_clk(spi_clk), .chip_select(chip_select), .MOSI(MOSI),
        .finish(finish), .data_out(data_out)
    );

    // Behavioural slave. Sampling edge is rising when CPOL == CPHA.
    wire sck = (CPOL == CPHA) ? spi_clk : ~spi_clk;   // rising = sample
    always @(negedge chip_select) begin
        shifter = reply;
        if (CPHA == 0) begin MISO = shifter[7]; shifter = shifter << 1; end
    end
    always @(negedge sck) if (!chip_select) begin MISO = shifter[7]; shifter = shifter << 1; end
    always @(posedge sck) if (!chip_select) captured = {captured[6:0], MOSI};

    task transfer(input [7:0] tx, input [7:0] rx);
        begin
            @(negedge clk); data_in = tx; reply = rx; start = 1;
            @(negedge clk); start = 0;
            @(posedge finish); @(negedge clk);
            if (captured !== tx || data_out !== rx) errors = errors + 1;
            $display("sent=%h seen=%h | replied=%h received=%h", tx, captured, rx, data_out);
            repeat (3) @(negedge clk);
        end
    endtask

    initial begin
        $dumpfile("SPI_Master_tb.vcd");
        $dumpvars(0, SPI_Master_tb);
        repeat (2) @(negedge clk); rst_n = 1;
        transfer(8'hA5, 8'h3C);
        transfer(8'h9A, 8'hC3);
        $display("CPOL=%0d CPHA=%0d errors=%0d", CPOL, CPHA, errors);
        $finish;
    end
endmodule
