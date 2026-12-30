`timescale 1ns/1ps
module SPI_Loopback_tb;
    parameter CPOL = 0, CPHA = 0;

    reg        clk = 0, rst_n = 0, start = 0;
    reg  [7:0] m_in = 0, s_in = 0;
    wire [7:0] m_out, s_out;
    wire       finish, valid;
    integer    i, errors = 0, valids = 0;

    always #10 clk = ~clk;
    always @(posedge clk) if (valid) valids = valids + 1;

    SPI_Loopback #(.CPOL(CPOL), .CPHA(CPHA)) dut (
        .clk(clk), .rst_n(rst_n), .data_master_in(m_in), .data_slave_in(s_in),
        .start_master(start), .finish_master(finish),
        .data_master_out(m_out), .data_slave_out(s_out), .data_valid_slave(valid)
    );

    task transfer(input [7:0] m, input [7:0] s);
        begin
            @(negedge clk); m_in = m; s_in = s; start = 1;
            @(negedge clk); start = 0;
            @(posedge finish);
            repeat (5) @(negedge clk);
            if (s_out !== m || m_out !== s) begin
                errors = errors + 1;
                $display("FAIL m=%h s_out=%h  s=%h m_out=%h", m, s_out, s, m_out);
            end
        end
    endtask

    initial begin
        $dumpfile("SPI_Loopback_tb.vcd");
        $dumpvars(0, SPI_Loopback_tb);
        repeat (2) @(negedge clk); rst_n = 1;
        transfer(8'hA5, 8'h3C);
        transfer(8'h9A, 8'hC3);
        transfer(8'h00, 8'hFF);
        transfer(8'hFF, 8'h00);
        transfer(8'h01, 8'h80);
        for (i = 0; i < 200; i = i + 1) transfer($random, $random);
        if (valids !== 205) errors = errors + 1;
        $display("CPOL=%0d CPHA=%0d transfers=205 valid_pulses=%0d errors=%0d",
                 CPOL, CPHA, valids, errors);
        $finish;
    end

    initial begin #2_000_000; $display("FAIL: timeout"); $finish; end
endmodule
