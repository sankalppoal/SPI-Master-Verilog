module spi_master(
    input wire clk,
    input wire rst,
    input wire start,
    input wire [7:0] data_in,
    input wire miso,

    output reg mosi,
    output reg sck,
    output reg cs,
    output reg [7:0] data_out,
    output reg busy
);

    parameter CLK_DIV = 4;

    localparam IDLE     = 2'b00,
               TRANSFER = 2'b01,
               FINISH   = 2'b10;

    reg [1:0] state;
    reg [7:0] tx_shift_reg;
    reg [7:0] rx_shift_reg;
    reg [3:0] bit_count;
    reg [15:0] clk_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state        <= IDLE;
            tx_shift_reg <= 0;
            rx_shift_reg <= 0;
            bit_count    <= 0;
            clk_count    <= 0;
            mosi         <= 0;
            sck          <= 0;
            cs           <= 1;
            busy         <= 0;
            data_out     <= 0;
        end else begin
            case (state)

                IDLE: begin
                    cs        <= 1;
                    sck       <= 0;
                    busy      <= 0;
                    clk_count <= 0;
                    bit_count <= 0;

                    if (start) begin
                        tx_shift_reg <= data_in;
                        rx_shift_reg <= 0;
                        mosi         <= data_in[7];
                        cs           <= 0;
                        busy         <= 1;
                        state        <= TRANSFER;
                    end
                end

                TRANSFER: begin
                    if (clk_count == CLK_DIV - 1) begin
                        clk_count <= 0;

                        if (sck == 0) begin
                            // Rising edge: sample MISO
                            sck <= 1;
                            rx_shift_reg <=
                                {rx_shift_reg[6:0], miso};
                        end else begin
                            // Falling edge: prepare next MOSI bit
                            sck <= 0;

                            if (bit_count == 7) begin
                                state <= FINISH;
                            end else begin
                                bit_count <= bit_count + 1'b1;
                                tx_shift_reg <=
                                    {tx_shift_reg[6:0], 1'b0};
                                mosi <= tx_shift_reg[6];
                            end
                        end
                    end else begin
                        clk_count <= clk_count + 1'b1;
                    end
                end

                FINISH: begin
                    cs       <= 1;
                    busy     <= 0;
                    sck      <= 0;
                    data_out <= rx_shift_reg;
                    state    <= IDLE;
                end

                default: state <= IDLE;

            endcase
        end
    end

endmodule
