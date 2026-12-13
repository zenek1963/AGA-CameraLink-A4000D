`timescale 1ns/1ps
// Simulation only; real hardware uses the Quartus altpll wrapper.
module clock_108(input wire refclk,output wire sys_clk,ram_clk,output reg locked=0);
    reg c=0;always #4.630 c=~c;
    initial begin repeat(8)@(posedge refclk);locked=1;end
    assign sys_clk=c;assign ram_clk=c;
endmodule
