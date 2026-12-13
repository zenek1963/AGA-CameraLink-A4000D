// One clock domain (108 MHz). Whole-line capture and a one-line-ahead scanout.
// The physical SDRAM uses 1080 consecutive words per row, the E05 RGB888 layout.
module frame_store(
    input wire clk,reset,mem_ready,mem_done,write_take,read_valid,
    output wire req,wr, output wire [21:0] mem_address, output wire [2:0] bursts_minus_one,
    input wire [15:0] read_data, output wire [15:0] write_data,
    input wire cap_empty, cap_odd, cap_lace, input wire [8:0] cap_line,
    input wire [15:0] cap_field, input wire [47:0] cap_pair,
    output wire cap_pop, output wire [8:0] cap_pair_address,
    input wire tick, input wire [9:0] x,y, output wire [23:0] pixel,
    output reg display_valid
);
    typedef enum logic [1:0] {IDLE,ISSUE,TRANSFER} state_t;
    state_t state;
    reg writing,display_page,display_lace,pending_page,pending_lace;
    reg partial,even_complete; reg [8:0] expect_line; reg [15:0] stamp,even_stamp;
    reg [3:0] stale;
    reg rd_pending; reg [9:0] requested_y,read_y;
    reg [21:0] next_address;
    reg [7:0] bursts_left;
    reg [6:0] active_batch;
    reg [8:0] pair_index;
    reg [1:0] lane;
    reg [15:0] high_word,middle_word;
    reg [47:0] output_lines[0:1023];
    reg [10:0] loaded_tag[0:1];
    reg [1:0] loaded_valid;
    reg [47:0] display_pair;
    wire start_of_line=tick && x==0;
    wire boundary=start_of_line && y==576;
    wire [9:0] desired_y=(y==624) ? 10'd0 : y+1'b1;
    wire want_read=start_of_line && display_valid && (y<575 || y==624);
    wire new_field=cap_line==0;
    wire accept_capture= !pending_page && (new_field ?
        (!cap_lace || !cap_odd || (even_complete && cap_field==even_stamp+16'd1)) :
        (partial && cap_line==expect_line && cap_field==stamp));
    wire choose_read=(rd_pending || want_read);
    wire [9:0] chosen_y=want_read ? desired_y : requested_y;
    wire [9:0] phys_y=display_lace ? chosen_y : {chosen_y[9:1],1'b0};
    wire [9:0] write_y={cap_line,cap_lace && cap_odd};
    function automatic [21:0] row_base(input bit page, input [9:0] yy);
        row_base=(page ? 22'd622080 : 22'd0)+yy*22'd1080;
    endfunction
    wire [5:0] bank_bursts=6'd32-{1'b0,next_address[7:3]};
    wire [5:0] limit=(bank_bursts>8) ? 6'd8 : bank_bursts;
    wire [5:0] batch=(bursts_left<limit) ? bursts_left[5:0]:limit;
    assign bursts_minus_one=batch[2:0]-3'd1;
    assign mem_address=next_address;
    assign wr=writing;
    assign req=(state==ISSUE);
    wire last_batch=(bursts_left==active_batch);
    assign cap_pop=!reset && ((!cap_empty && state==IDLE && !choose_read && !boundary && !accept_capture) ||
                         (state==TRANSFER && mem_done && last_batch && writing));
    assign cap_pair_address=pair_index+((write_take && lane==2)?9'd1:9'd0);
    assign write_data=(lane==0)?cap_pair[47:32]:(lane==1)?cap_pair[31:16]:cap_pair[15:0];
    wire line_valid=display_valid && loaded_valid[y[0]] && loaded_tag[y[0]]=={display_page,y};
    assign pixel=line_valid ? (x[0]?display_pair[23:0]:display_pair[47:24]) : 24'h0;

    always_ff @(posedge clk) begin
        if(tick && x==863)display_pair<=output_lines[{(y==624 ? 1'b0 : !y[0]),9'b0}];
        else if(tick)display_pair<=output_lines[{y[0],x[9:1]+{8'd0,x[0]}}];
        else display_pair<=output_lines[{y[0],x[9:1]}];
        if(reset)begin
            state<=IDLE;writing<=0;display_page<=0;display_lace<=0;display_valid<=0;
            pending_page<=0;pending_lace<=0;partial<=0;even_complete<=0;
            stamp<=0;even_stamp<=0;expect_line<=0;stale<=0;rd_pending<=0;
            requested_y<=0;read_y<=0;next_address<=0;bursts_left<=0;active_batch<=0;
            pair_index<=0;lane<=0;loaded_valid<=0;high_word<=0;middle_word<=0;
        end else begin
            if(want_read)begin requested_y<=desired_y;rd_pending<=1;end
            if(boundary)begin
                rd_pending<=0;
                if(pending_page)begin
                    display_page<=!display_page;display_valid<=1;display_lace<=pending_lace;
                    pending_page<=0;loaded_valid<=0;stale<=0;
                end else if(stale!=15)stale<=stale+1'b1;
                else begin display_valid<=0;partial<=0;even_complete<=0;end
            end
            case(state)
                IDLE: if(!boundary)begin
                    if(choose_read)begin
                        next_address<=row_base(display_page,phys_y);
                        read_y<=chosen_y;rd_pending<=0;writing<=0;
                        bursts_left<=135;pair_index<=0;lane<=0;state<=ISSUE;
                        loaded_valid[chosen_y[0]]<=0;
                    end else if(!cap_empty)begin
                        if(new_field)even_complete<=0;
                        if(accept_capture)begin
                            next_address<=row_base(!display_page,write_y);writing<=1;
                            bursts_left<=135;pair_index<=0;lane<=0;state<=ISSUE;
                        end else partial<=0;
                    end
                end
                ISSUE: if(mem_ready)begin state<=TRANSFER;active_batch<=batch;end
                TRANSFER:begin
                    if(write_take || read_valid)begin
                        if(read_valid)begin
                            case(lane)
                                0:high_word<=read_data;
                                1:middle_word<=read_data;
                                2:output_lines[{read_y[0],pair_index}]<={high_word,middle_word,read_data};
                                default:;
                            endcase
                        end
                        if(lane==2)begin lane<=0;pair_index<=pair_index+1'b1;end
                        else lane<=lane+1'b1;
                    end
                    if(mem_done)begin
                        if(last_batch)begin
                            state<=IDLE;
                            if(writing)begin
                                stamp<=cap_field;expect_line<=cap_line+1'b1;partial<=cap_line!=287;
                                if(cap_line==287)begin
                                    if(cap_lace && !cap_odd)begin even_complete<=1;even_stamp<=cap_field;end
                                    else begin pending_page<=1;pending_lace<=cap_lace;end
                                end
                            end else begin
                                loaded_tag[read_y[0]]<={display_page,read_y};
                                loaded_valid[read_y[0]]<=1;
                            end
                        end else begin
                            next_address<=next_address+{active_batch,3'b000};
                            bursts_left<=bursts_left-active_batch;state<=ISSUE;
                        end
                    end
                end
                default:state<=IDLE;
            endcase
        end
    end
endmodule
