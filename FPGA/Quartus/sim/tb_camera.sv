`timescale 1ns/1ps
module tb_camera;
    logic clk_27m=0,aga_c28d=0,pi_absent=1;always #18.519 clk_27m=~clk_27m;always #17.621 aga_c28d=~aga_c28d;
    logic aga_hs_n=1,aga_vs_n=1,aga_blank=1;logic [23:0] aga_rgb=0;
    wire [11:0] px;wire low_latch,br_hvalid,br_vvalid,br_pclk,br_reset_n;tri1 cfg_scl,cfg_sda;
    wire sdram_clk,sdram_cke,sdram_cs_n,sdram_ras_n,sdram_cas_n,sdram_we_n;
    wire [11:0] sdram_a;wire [1:0] sdram_ba,sdram_dqm;wire [15:0] sdram_dq;
    bridge_target target(cfg_scl,cfg_sda,1'b0);
    cameralink dut(.*);
    mt48_model ram(.clk(sdram_clk),.reset(dut.reset),.*);
    int lace=0;initial begin if(!$value$plusargs("lace=%d",lace))lace=0;#2500;pi_absent=0;end
    function automatic [23:0] color(input integer x,y);
        color={8'(x^8'h9b),8'(y^(x>>3)^8'h52),8'((x*13)^(y*7)^8'had)};
    endfunction
    int h=0,field_age=0,raw_line=0,field=0,field_len;
    bit odd_field=0;
    always @(posedge aga_c28d)begin
        field_len=lace?312*1816+908:312*1816;
        if(h==0)raw_line++;
        if(field_age==0)begin raw_line=0;odd_field=h==908;field++;end
        aga_hs_n=(h>=120);aga_vs_n=(field_age>=3*1816);
        aga_blank=(h<273 || h>=1713 || raw_line<20 || raw_line>=308);
        aga_rgb=aga_blank ? 24'h0 :
            color((h-273)/2,lace ? ((raw_line-20)*2+int'(odd_field)) : raw_line-20);
        h=(h==1815)?0:h+1;field_age=(field_age==field_len-1)?0:field_age+1;
    end

    logic [11:0] low;
    always @(posedge low_latch) low<=px;
    wire [23:0] pd={px,low};
    wire [15:0] fitted_color={pd[23:19],pd[15:10],pd[7:3]};
    bit oldv=0, checking=0;
    int column=0,row=0,checked=0;
    logic [23:0] expected_rgb;
    logic [15:0] expected;
    always @(posedge br_pclk)begin
        if(!oldv && br_vvalid)begin column=0;row=0;end
        if(br_hvalid)begin
            if(!br_vvalid)$fatal(1,"line outside frame");
            expected_rgb=color(column,lace?row:row/2);
            expected={expected_rgb[23:19],expected_rgb[15:10],expected_rgb[7:3]};
            if(column==0 && row==0 && !checking && fitted_color===expected)checking=1;
            if(checking)begin
                if(fitted_color!==expected)$fatal(1,"pixel mismatch %0d,%0d got %h expected %h",column,row,fitted_color,expected);
                checked++;
            end
            column++;if(column==720)begin column=0;row++;end
        end
        if(oldv && !br_vvalid && checking)begin
            if(checked!=414720 || row!=576 || target.transactions!=29)$fatal(1,"incomplete frame or configuration");
            $display("PASS PAL lace=%0d: 414720 pixels at Toshiba parallel pins, 576 lines, 29 I2C writes",lace);$finish;
        end
        oldv=br_vvalid;
    end
    initial begin repeat(14) #20000000; $fatal(1,"timeout, transactions=%0d state=%0d",target.transactions,dut.setup.state); end
endmodule
