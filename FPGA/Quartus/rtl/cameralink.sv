// Local bridge controller. No camera GPIO or I2C bus is driven on the Raspberry Pi.
module cameralink #(
    parameter COLOR_BARS=0, parameter PACKED_PD=0
)(
    input wire clk_27m, aga_c28d, aga_hs_n, aga_vs_n, aga_blank,
    input wire [23:0] aga_rgb,
    output logic [11:0] px,
    output logic low_latch, br_pclk, br_hvalid, br_vvalid,
    input wire pi_absent, inout wire cfg_scl,cfg_sda, output wire br_reset_n,
    output wire sdram_clk,sdram_cke,sdram_cs_n,sdram_ras_n,sdram_cas_n,sdram_we_n,
    output wire [11:0] sdram_a, output wire [1:0] sdram_ba,sdram_dqm,
    inout wire [15:0] sdram_dq
);
    wire clk,locked;
    clock_108 pll(.refclk(clk_27m),.sys_clk(clk),.ram_clk(sdram_clk),.locked(locked));
    (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [2:0] sr_sys,sr_in;
    always_ff @(posedge clk or negedge locked)
        if(!locked)sr_sys<=0;else sr_sys<={sr_sys[1:0],1'b1};
    always_ff @(negedge aga_c28d or negedge locked)
        if(!locked)sr_in<=0;else sr_in<={sr_in[1:0],1'b1};
    wire reset=!sr_sys[2],reset_in=!sr_in[2];

    (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [2:0] present_sync;
    always_ff @(posedge clk) begin
        if(reset) present_sync <= 0;
        else present_sync <= {present_sync[1:0], !pi_absent};
    end
    wire bridge_ready;
    bridge_init setup(.clk(clk), .reset(reset || !present_sync[2]), .scl(cfg_scl),
        .sda(cfg_sda), .reset_n(br_reset_n), .ready(bridge_ready));
    logic [1:0] phase;
    wire tick=phase==3;
    wire [9:0] x,y;wire de,hs_n,vs_n,vblank_start,display_valid;
    wire [23:0] pixel;
    video_576p timing(.*);
    // Launch frame-valid only at a full-frame boundary after the CSI bridge is ready.
    logic streaming;
    always_ff @(posedge clk) begin
        if(reset || !bridge_ready) streaming <= 0;
        else if(tick && x==863 && y==624) streaming <= 1;
    end
    logic [23:0] bars;
    always_comb begin
        if(x<90) bars=24'hffffff;
        else if(x<180) bars=24'hffff00;
        else if(x<270) bars=24'h00ffff;
        else if(x<360) bars=24'h00ff00;
        else if(x<450) bars=24'hff00ff;
        else if(x<540) bars=24'hff0000;
        else if(x<630) bars=24'h0000ff;
        else bars=24'h000000;
    end
    wire [23:0] rgb=COLOR_BARS?bars:pixel;
    wire [15:0] rgb565={rgb[23:19],rgb[15:10],rgb[7:3]};
    // All 24 PD wires are physically present. PACKED_PD selects the alternative
    // low-16-bit bus arrangement for a bridge input alignment test.
    wire [23:0] pd=PACKED_PD?{8'b0,rgb565}:{rgb[23:19],3'b0,rgb[15:10],2'b0,rgb[7:3],3'b0};
    always_ff @(posedge clk) begin
        if(reset) begin phase<=0; px<=0; low_latch<=0; br_pclk<=0; br_hvalid<=0; br_vvalid<=0;end
        else begin
            phase<=phase+1'b1;
            case(phase)
                0: begin px<=pd[11:0]; br_hvalid<=de && streaming; br_vvalid<=y<576 && streaming; end
                1: begin low_latch<=1; br_pclk<=0; end
                2: begin low_latch<=0;px<=pd[23:12];end
                3: br_pclk<=1;
            endcase
        end
    end
    wire cap_empty,cap_odd,cap_lace,cap_pop;
    wire [8:0] cap_line,cap_pair_address;wire [15:0] cap_field;wire [47:0] cap_pair;
    aga_capture capture(.reset_mem(reset),.pop(cap_pop),.pair_address(cap_pair_address),
        .pair_data(cap_pair),.empty(cap_empty),.odd(cap_odd),.interlaced(cap_lace),
        .line_number(cap_line),.field_number(cap_field),.*);
    wire mem_ready,mem_done,req,wr,write_take,read_valid,initialized;
    wire [21:0] mem_address;wire [2:0] bursts_minus_one;wire [15:0] write_data,read_data;
    frame_store frames(.*);
    sdram_stream memory(.ready(mem_ready),.done(mem_done),.write_req(wr),.address(mem_address),.*);
endmodule
