// TC358748 bring-up profile. Register addresses are transmitted big endian.
// Wide register writes transfer low 16-bit word first, high 16-bit word second.
module bridge_init #(parameter integer QUARTER=360, RESET_TICKS=1080000, WAIT_TICKS=216000)(
    input wire clk,reset, inout wire scl,sda, output logic reset_n,ready
);
    localparam integer LAST=28;
    localparam [3:0] HOLD=0, PREWAIT=1, LOAD=2, START=3, BIT0=4, BIT1=5, BIT2=6,
        BIT3=7, STOP0=8, STOP1=9, STOP2=10, POST=11, RUN=12, FAIL=13;
    logic [3:0] state;
    logic [5:0] step;
    logic [20:0] timer;
    logic [8:0] div_count;
    logic [13:0] stall;
    logic [2:0] byte_no;
    logic [3:0] bit_no;
    logic pull_clk,pull_data,failed;
    assign scl=pull_clk?1'b0:1'bz;
    assign sda=pull_data?1'b0:1'bz;
    (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [1:0] csync,dsync;
    always_ff @(posedge clk)begin csync<={csync[0],scl};dsync<={dsync[0],sda};end
    function automatic [48:0] entry(input logic [5:0] index);
        case(index)
            0: entry = 49'h0000200000001; // reset logic
            1: entry = 49'h0000200000000; // release software reset
            2: entry = 49'h0001600000013; // 27 MHz times 20 = 540 Mb/s
            3: entry = 49'h0001800000003; // PLL enable
            4: entry = 49'h0001800000013; // PLL clock enable
            5: entry = 49'h0000800000050; // peripheral RGB565
            6: entry = 49'h0000400000000; // one lane; parallel disabled
            7: entry = 49'h0000600000050; // FIFO start threshold in 32-bit words
            8: entry = 49'h00022000005a0; // 720 RGB565 pixels
            9: entry = 49'h10210000013c6; // initial LP period 150 us
            10: entry = 49'h1021400000003; // LPX = 4 byte clocks
            11: entry = 49'h1021800001003; // clock prepare 4 ticks, zero 17 ticks
            12: entry = 49'h1021c00000005; // clock trail
            13: entry = 49'h1022000000804; // HS prepare 5 ticks, zero 9 ticks
            14: entry = 49'h10224000041eb; // wake-up >=1 ms
            15: entry = 49'h102280000000c; // clock post
            16: entry = 49'h1022c00000007; // HS trail
            17: entry = 49'h1023800000000; // non-continuous clock
            18: entry = 49'h1014000000000; // enable clock lane
            19: entry = 49'h1014400000000; // enable D0
            20: entry = 49'h1014800000001; // disable D1
            21: entry = 49'h1014c00000001; // disable D2
            22: entry = 49'h1015000000001; // disable D3
            23: entry = 49'h1023400000003; // enable clock and D0 TX regulators
            24: entry = 49'h1020400000001; // start PPI
            25: entry = 49'h1051800000001; // start CSI
            26: entry = 49'h10500a3008080; // CSI transmit, one data lane
            27: entry = 49'h0003200000000; // clear stop and pointer reset
            28: entry = 49'h0000400000040; // enable parallel port
            default: entry = 0;
        endcase
    endfunction
    wire [48:0] word=entry(step);
    logic [7:0] data;
    always_comb case(byte_no)
        0:data=8'h1c; // 7-bit target 0x0e, write
        1:data=word[47:40];
        2:data=word[39:32];
        3:data=word[15:8];
        4:data=word[7:0];
        5:data=word[31:24];
        6:data=word[23:16];
        default:data=0;
    endcase
    always_ff @(posedge clk) begin
        if(reset) begin
            state<=HOLD;reset_n<=0;ready<=0;timer<=0;div_count<=0;step<=0;
            byte_no<=0;bit_no<=0;pull_clk<=0;pull_data<=0;failed<=0;stall<=0;
        end else if(state==HOLD || state==PREWAIT || state==POST) begin
            if(timer==(state==HOLD?RESET_TICKS:WAIT_TICKS)-1)begin
                timer<=0;
                if(state==HOLD)begin reset_n<=1;state<=PREWAIT;end
                else state<=LOAD;
            end else timer<=timer+1'b1;
        end else if(state==RUN)ready<=1;
        else if(state==FAIL)begin
            // Retry from hardware reset, so that a partial transaction cannot start video.
            state<=HOLD;reset_n<=0;ready<=0;timer<=0;step<=0;pull_clk<=0;pull_data<=0;
        end else if(div_count==QUARTER-1)begin
            div_count<=0;
            case(state)
                LOAD:begin byte_no<=0;bit_no<=0;failed<=0;stall<=0;state<=START;end
                START:begin
                    if(csync[1] && dsync[1])begin pull_data<=1;state<=BIT0;stall<=0;end
                    else if(&stall)state<=FAIL;else stall<=stall+1'b1;
                end
                BIT0:begin pull_clk<=1;state<=BIT1;end
                BIT1:begin pull_data<=bit_no==8?1'b0:!data[7-bit_no];state<=BIT2;end
                BIT2:begin pull_clk<=0;state<=BIT3;end
                BIT3:begin
                    if(!csync[1])begin if(&stall)state<=FAIL;else stall<=stall+1'b1;end
                    else begin
                        stall<=0;pull_clk<=1;
                        if(bit_no==8)begin
                            bit_no<=0;
                            if(dsync[1])begin failed<=1;state<=STOP0;end
                            else if(byte_no==(word[48]?6:4))state<=STOP0;
                            else begin byte_no<=byte_no+1'b1;state<=BIT1;end
                        end else begin bit_no<=bit_no+1'b1;state<=BIT1;end
                    end
                end
                STOP0:begin pull_data<=1;state<=STOP1;end
                STOP1:begin pull_clk<=0;state<=STOP2;end
                STOP2:begin
                    if(!csync[1])begin if(&stall)state<=FAIL;else stall<=stall+1'b1;end
                    else begin
                        pull_data<=0;timer<=0;
                        if(failed)state<=FAIL;
                        else if(step==LAST)state<=RUN;
                        else begin
                            step<=step+1'b1;
                            if(step==0 || step==1 || step==3)state<=POST;else state<=LOAD;
                        end
                    end
                end
                default:state<=FAIL;
            endcase
        end else div_count<=div_count+1'b1;
    end
endmodule
