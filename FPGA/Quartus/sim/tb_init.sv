`timescale 1ns/1ps
module tb_init;
  reg clk=0, reset=1, nack=1; always #5 clk=~clk;
  tri1 scl,sda;wire reset_n,ready;
  bridge_init #(.QUARTER(8),.RESET_TICKS(40),.WAIT_TICKS(40)) dut(clk,reset,scl,sda,reset_n,ready);
  bridge_target target(scl,sda,nack);
  integer n,i;reg [55:0] expected;integer size_bytes;
  initial begin
    repeat(5)@(posedge clk);reset<=0;
    wait(target.transactions==1);wait(!reset_n);
    if(ready)$fatal(1,"enabled after NACK");nack=0;
    for(n=0;n<29;n=n+1)begin
      wait(target.transactions==n+2);
      case(n)
        0: begin size_bytes=5;expected=56'h1c000200010000; end
        1: begin size_bytes=5;expected=56'h1c000200000000; end
        2: begin size_bytes=5;expected=56'h1c001600130000; end
        3: begin size_bytes=5;expected=56'h1c001800030000; end
        4: begin size_bytes=5;expected=56'h1c001800130000; end
        5: begin size_bytes=5;expected=56'h1c000800500000; end
        6: begin size_bytes=5;expected=56'h1c000400000000; end
        7: begin size_bytes=5;expected=56'h1c000600500000; end
        8: begin size_bytes=5;expected=56'h1c002205a00000; end
        9: begin size_bytes=7;expected=56'h1c021013c60000; end
        10: begin size_bytes=7;expected=56'h1c021400030000; end
        11: begin size_bytes=7;expected=56'h1c021810030000; end
        12: begin size_bytes=7;expected=56'h1c021c00050000; end
        13: begin size_bytes=7;expected=56'h1c022008040000; end
        14: begin size_bytes=7;expected=56'h1c022441eb0000; end
        15: begin size_bytes=7;expected=56'h1c0228000c0000; end
        16: begin size_bytes=7;expected=56'h1c022c00070000; end
        17: begin size_bytes=7;expected=56'h1c023800000000; end
        18: begin size_bytes=7;expected=56'h1c014000000000; end
        19: begin size_bytes=7;expected=56'h1c014400000000; end
        20: begin size_bytes=7;expected=56'h1c014800010000; end
        21: begin size_bytes=7;expected=56'h1c014c00010000; end
        22: begin size_bytes=7;expected=56'h1c015000010000; end
        23: begin size_bytes=7;expected=56'h1c023400030000; end
        24: begin size_bytes=7;expected=56'h1c020400010000; end
        25: begin size_bytes=7;expected=56'h1c051800010000; end
        26: begin size_bytes=7;expected=56'h1c05008080a300; end
        27: begin size_bytes=5;expected=56'h1c003200000000; end
        28: begin size_bytes=5;expected=56'h1c000400400000; end
      endcase
      if(target.count!=size_bytes)$fatal(1,"length of transfer %0d",n);
      for(i=0;i<size_bytes;i=i+1)
        if(target.bytes[i]!==expected[55-i*8-:8])$fatal(1,"transfer %0d byte %0d",n,i);
    end
    wait(ready);reset=1;repeat(3)@(posedge clk);
    if(reset_n || ready)$fatal(1,"power-loss gating");
    $display("PASS: NACK, hardware reset/retry, all 29 writes checked byte by byte, Pi power-loss inhibit");$finish;
  end
  initial begin #2000000;$fatal(1,"init timeout");end
endmodule
