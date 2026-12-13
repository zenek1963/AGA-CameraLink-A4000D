// MAX 10 PLL. The board oscillator is 27 MHz; C0 clocks logic and C1 drives the SDRAM clock pin.
module clock_108(input wire refclk,output wire sys_clk,ram_clk,locked);
    wire [4:0] clocks;
    altpll #(.intended_device_family("MAX 10"),.operation_mode("NORMAL"),
        .inclk0_input_frequency(37037),.compensate_clock("CLK0"),
        .clk0_multiply_by(4),.clk0_divide_by(1),.clk0_phase_shift("0"),
        .clk1_multiply_by(4),.clk1_divide_by(1),.clk1_phase_shift("0"),
        .port_inclk0("PORT_USED"),.port_clk0("PORT_USED"),.port_clk1("PORT_USED"),
        .port_locked("PORT_USED"),.width_clock(5)) impl(
        .inclk({1'b0,refclk}),.areset(1'b0),.pllena(1'b1),.pfdena(1'b1),
        .clkena(6'b111111),.extclkena(4'b1111),.fbin(1'b1),
        .clk(clocks),.locked(locked));
    assign sys_clk=clocks[0];assign ram_clk=clocks[1];
endmodule
