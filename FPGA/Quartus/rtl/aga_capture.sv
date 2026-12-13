// Four-line dual-clock buffer. Only completed 720-pixel lines become visible to the memory clock.
// C28D is sampled on its falling edge, then divided by two for the PAL HiRes sample grid.
module aga_capture #(
    parameter integer FIRST_PIXEL_TICK=272, FIRST_LINE=20
)(
    input wire aga_c28d, reset_in, input wire [23:0] aga_rgb,
    input wire aga_hs_n, aga_vs_n, aga_blank,
    input wire clk, reset_mem, pop,
    input wire [8:0] pair_address,
    output logic [47:0] pair_data,
    output wire empty, odd, interlaced, output wire [8:0] line_number,
    output wire [15:0] field_number
);
    localparam integer LAST_PIXEL_TICK=FIRST_PIXEL_TICK+2*719;
    logic [2:0] rd_bin, rd_gray, wr_bin, wr_gray;
    (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [2:0] rd_meta,rd_sync,wr_meta,wr_sync;
    wire full = wr_gray == {~rd_sync[2:1],rd_sync[0]};
    assign empty = rd_gray == wr_sync;
    logic [47:0] lines [0:2047];
    logic [26:0] metadata [0:3];
    assign {field_number,interlaced,odd,line_number}=metadata[rd_bin[1:0]];
    logic hs_d,vs_d,blank_level,phase_odd,last_phase,lace,have_field,accept_line;
    logic [2:0] good_lines;
    logic [15:0] field_id;
    logic [11:0] htick;
    logic [9:0] vline;
    logic [23:0] first_pixel;
    wire hs_start=hs_d && !aga_hs_n;
    wire vs_start=vs_d && !aga_vs_n;
    // At nominal PAL line length (~1816 master clocks) VS begins near HS or half a line away.
    wire half_line=!hs_start && htick>=454 && htick<1362;
    wire [10:0] active_tick=htick-FIRST_PIXEL_TICK;
    wire [8:0] row_index=vline-FIRST_LINE;
    wire [23:0] pixel=(aga_blank==blank_level) ? 24'h0 : aga_rgb;
    function automatic [2:0] gray(input [2:0] v);gray=(v>>1)^v;endfunction
    always_ff @(posedge clk) begin
        if(reset_mem)begin rd_bin<=0;rd_gray<=0;wr_meta<=0;wr_sync<=0;end
        else begin
            wr_meta<=wr_gray;wr_sync<=wr_meta;
            if(pop && !empty)begin rd_bin<=rd_bin+1'b1;rd_gray<=gray(rd_bin+3'd1);end
        end
        pair_data<=lines[{rd_bin[1:0],pair_address}];
    end
    always_ff @(negedge aga_c28d) begin
        if(reset_in)begin
            hs_d<=1;vs_d<=1;rd_meta<=0;rd_sync<=0;wr_bin<=0;wr_gray<=0;
            htick<=0;vline<=0;field_id<=0;phase_odd<=0;last_phase<=0;lace<=0;
            have_field<=0;accept_line<=0;good_lines<=0;blank_level<=0;first_pixel<=0;
        end else begin
            hs_d<=aga_hs_n;vs_d<=aga_vs_n;rd_meta<=rd_gray;rd_sync<=rd_meta;
            if(!aga_hs_n && htick==32) blank_level<=aga_blank;
            if(hs_start)begin
                if(htick>=1780 && htick<=1850)begin
                    if(good_lines!=7)good_lines<=good_lines+1'b1;
                end else begin good_lines<=0;have_field<=0;end
                htick<=0;
                if(vline!=1023)vline<=vline+1'b1;
                accept_line<=have_field && good_lines==7 && !full &&
                             vline>=FIRST_LINE-1 && vline<FIRST_LINE+287;
            end else if(htick!=4095)htick<=htick+1'b1;
            if(vs_start)begin
                // The first complete measured field establishes PAL cadence.
                have_field<=good_lines==7 && vline>=309 && vline<=315;
                phase_odd<=half_line;last_phase<=half_line;lace<=half_line!=last_phase;
                field_id<=field_id+1'b1;vline<=0;accept_line<=0;
            end
            if(!hs_start && !vs_start && accept_line && htick>=FIRST_PIXEL_TICK &&
               htick<=LAST_PIXEL_TICK && !active_tick[0])begin
                if(!active_tick[1])first_pixel<=pixel;
                else begin
                    lines[{wr_bin[1:0],active_tick[10:2]}]<={first_pixel,pixel};
                    if(htick==LAST_PIXEL_TICK)begin
                        metadata[wr_bin[1:0]]<={field_id,lace,phase_odd,row_index};
                        wr_bin<=wr_bin+1'b1;wr_gray<=gray(wr_bin+3'd1);accept_line<=0;
                    end
                end
            end
        end
    end
endmodule
