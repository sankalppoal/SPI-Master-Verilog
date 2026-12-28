// Code your testbench here
// or browse Examples
`timescale 1ns/1ps

module tb_spi_master;

    reg clk;
    reg rst;
    reg start;
    reg [7:0] data_in;
    reg miso;

    wire mosi;
    wire sck;
    wire cs;
    wire [7:0] data_out;
    wire busy;

    reg [7:0] slave_data;
    reg [7:0] slave_rx;
    integer bit_index;

    spi_master #(.CLK_DIV(4)) dut (
        .clk      (clk),
        .rst      (rst),
        .start    (start),
        .data_in  (data_in),
        .miso     (miso),
        .mosi     (mosi),
        .sck      (sck),
        .cs       (cs),
        .data_out (data_out),
        .busy     (busy)
    );

    // System clock: 100 MHz
    initial clk = 0;
    always #5 clk = ~clk;

    // Slave: prepare first bit when selected
    always @(negedge cs) begin
        bit_index = 7;
        slave_rx = 0;
        miso = slave_data[7];
    end

    // Slave: sample MOSI on rising SCK
    always @(posedge sck) begin
        if (!cs) begin
            slave_rx = {slave_rx[6:0], mosi};
        end
    end

    // Slave: change MISO on falling SCK
    always @(negedge sck) begin
        if (!cs && bit_index > 0) begin
            bit_index = bit_index - 1;
            miso = slave_data[bit_index];
        end
    end

    // SPI transaction task
    task spi_transfer;
        input [7:0] tx_data;
        input [7:0] rx_data;

        begin
            @(negedge clk);
            data_in = tx_data;
            slave_data = rx_data;
            start = 1;

            @(negedge clk);
            start = 0;

            wait (busy == 1);
            wait (busy == 0);
            #1;

            $display("Master sent    = %h", tx_data);
            $display("Slave received = %h", slave_rx);
            $display("Slave sent     = %h", rx_data);
            $display("Master received= %h", data_out);

            if ((slave_rx === tx_data) &&
                (data_out === rx_data))
                $display("TEST PASSED");
            else
                $display("TEST FAILED");

            #100;
        end
    endtask

    initial begin
        $dumpfile("spi_master.vcd");
        $dumpvars(0, tb_spi_master);

        rst = 1;
        start = 0;
        data_in = 0;
        miso = 0;
        slave_data = 0;
        bit_index = 7;

        #30;
        @(negedge clk);
        rst = 0;

        // Test 1
        spi_transfer(8'hA5, 8'h3C);

        // Test 2
        spi_transfer(8'h55, 8'hAA);

        // Test 3
        spi_transfer(8'hFF, 8'h00);

        #100;
        $finish;
    end

    // Timeout to prevent infinite simulation
    initial begin
        #100000;
        $display("ERROR: Simulation timeout");
        $finish;
    end

endmodule
