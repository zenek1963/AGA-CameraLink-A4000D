`timescale 1ns/1ps
// I2C target on the PCB-local bus. Captures only bytes actually clocked on the wires.
// It models ACK/NACK, not the Toshiba parallel input or its D-PHY.
module bridge_target(input wire scl, inout wire sda, input wire nack);
    logic active=0, sink=0;
    integer bits=0, count=0, transactions=0;
    logic [7:0] by=0, bytes[0:7];
    assign sda = sink ? 1'b0 : 1'bz;
    always @(negedge sda) if(scl===1'b1 && !active) begin
        active=1; bits=0; count=0; by=0;
    end
    always @(posedge scl) if(active) begin
        if(bits==8) bits=9;
        else begin by={by[6:0],sda};bits=bits+1;if(bits==8)begin bytes[count]=by;count=count+1;end end
    end
    always @(negedge scl) if(active) begin
        if(bits==8)sink=!nack;
        else if(bits==9)begin sink=0;bits=0;end
    end
    always @(posedge sda) if(scl===1'b1 && active)begin
        active=0;transactions=transactions+1;
    end
endmodule
