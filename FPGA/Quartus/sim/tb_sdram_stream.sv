`timescale 1ns/1ps
// Independent BL8 command monitor and memory scoreboard; zero PCB flight time.
module tb_sdram_stream;
    reg clk=0,reset=1,req=0,write_req=0; always #4.63 clk=~clk;
    reg [21:0] address=0; reg [2:0] bursts_minus_one=0;
    wire ready,initialized,write_take,read_valid,done;
    reg [15:0] write_data=0; wire [15:0] read_data, sdram_dq;
    wire [11:0] sdram_a;wire [1:0] sdram_ba,sdram_dqm;
    wire sdram_cke,sdram_cs_n,sdram_ras_n,sdram_cas_n,sdram_we_n;
    sdram_stream dut(.*);
    reg [15:0] mem [0:4194303];
    integer row_open[0:3], last_act[0:3], last_close[0:3];
    integer refreshes=0, tick=0,last_ref=-9999, last_pre=-9999;
    integer read_due[0:15], pipe_addr[0:15], write_left=0, next_write=0, write_bank=0, rd_bank=0;
    reg ap_write=0;reg [15:0] mem_q;reg mem_oe=0;
    integer i,base,idx;reg mode_ok=0;
    assign sdram_dq=mem_oe ? mem_q : 16'bz;
    initial for (i=0;i<16;i=i+1) begin
        read_due[i]=-1; if(i<4)begin row_open[i]=-1;last_act[i]=-9999;last_close[i]=-9999;end
    end
    always @(posedge clk) begin
        tick=tick+1;
        idx=tick%16;
        // Real SDRAM launches valid data after the clock edge, clients sample the next rising edge.
        if(read_due[idx]==tick) begin mem_oe<=#3 1;mem_q<=#3 mem[pipe_addr[idx]];end
        else mem_oe<=#3 0;
        if(!reset && sdram_cke && !sdram_cs_n) begin
            case({sdram_ras_n,sdram_cas_n,sdram_we_n})
                3'b010:begin
                    if(!sdram_a[10] || tick<21600)$fatal(1,"initial precharge");
                    last_pre=tick;for(i=0;i<4;i=i+1)row_open[i]=-1;
                end
                3'b001:begin
                    if(last_pre<0 || tick-last_pre<3 || tick-last_ref<8)$fatal(1,"refresh timing");
                    for(i=0;i<4;i=i+1)if(row_open[i]>=0)$fatal(1,"refresh with open bank");
                    if(mode_ok && tick-last_ref>1687)$fatal(1,"refresh deadline");
                    last_ref=tick;refreshes=refreshes+1;
                end
                3'b000:begin
                    if(refreshes!=2 || sdram_a!==12'h033 || sdram_ba!==0 || tick-last_ref<8)
                        $fatal(1,"mode register sequence");
                    mode_ok=1;
                end
                3'b011:begin
                    if(!mode_ok || row_open[sdram_ba]>=0 || tick-last_close[sdram_ba]<3 || tick-last_ref<8)
                        $fatal(1,"invalid ACT");
                    row_open[sdram_ba]=sdram_a;last_act[sdram_ba]=tick;
                end
                3'b100,3'b101:begin
                    if(row_open[sdram_ba]<0 || tick-last_act[sdram_ba]<3 || sdram_a[2:0]!==0 ||
                       sdram_dqm!==0)$fatal(1,"column command / tRCD / DQM");
                    base=(row_open[sdram_ba]<<10)+(sdram_ba<<8)+sdram_a[7:0];
                    if(!sdram_we_n)begin
                        if(write_left!=0)$fatal(1,"overlap");
                        write_left=8;next_write=base;ap_write=sdram_a[10];write_bank=sdram_ba;
                    end else begin
                        for(i=0;i<8;i=i+1)begin
                            read_due[(tick+3+i)%16]=tick+3+i;pipe_addr[(tick+3+i)%16]=base+i;
                        end
                        if(sdram_a[10])begin row_open[sdram_ba]=-1;last_close[sdram_ba]=tick+7;end
                    end
                end
                3'b111: ;
                default:$fatal(1,"unexpected SDRAM command");
            endcase
            if (write_left!=0)begin
                if ((^sdram_dq)===1'bx || sdram_dqm!==0)$fatal(1,"undriven write");
                mem[next_write]=sdram_dq;next_write=next_write+1;write_left=write_left-1;
                if(write_left==0 && ap_write)begin row_open[write_bank]=-1;last_close[write_bank]=tick+2;end
            end
        end
    end
    function automatic [15:0] pattern(input integer a);
        pattern=(a^(a>>8)^(a>>16)^16'h5e39)*13;
    endfunction
    task automatic transfer(input bit wr,input integer a,n);
        integer wc;
        begin
            @(negedge clk);while(!ready)@(negedge clk);
            write_req=wr;address=a;bursts_minus_one=n-1;req=1;wc=0;
            @(negedge clk);req=0;
            while(!done)begin
                if(write_take)begin write_data=pattern(a+wc);wc=wc+1;end
                if(read_valid)begin
                    if(read_data!==pattern(a+wc))$fatal(1,"read address %h expected %h got %h",a+wc,pattern(a+wc),read_data);
                    wc=wc+1;
                end
                @(negedge clk);
            end
            if(wc!=n*8)$fatal(1,"word count");
        end
    endtask
    integer q,b,a,frame;
    initial begin
        repeat(5)@(negedge clk);reset=0;wait(initialized);
        for(frame=0;frame<2;frame=frame+1)
            for(b=0;b<4;b=b+1)
                for(q=1;q<=8;q=q+1)begin
                    // Distinct row/bank and last legal start column (no burst wrap).
                    a=((frame?4095:0)<<10)+(b<<8)+256-q*8;
                    transfer(1,a,q);transfer(0,a,q);
                end
        if(refreshes<3)$fatal(1,"no periodic refresh");
        $display("PASS SDRAM initialization, refresh under load, 64 write/read pairs, all banks and burst lengths 8..64");
        $finish;
    end
    initial begin #2000000;$fatal(1,"timeout");end
endmodule
