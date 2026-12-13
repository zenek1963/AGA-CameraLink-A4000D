// 27 MHz output, 720x576 at 50 Hz, CTA VIC 17/18 timing. Coordinates are active-first.
module video_576p (
    input wire clk, tick, reset,
    output logic [9:0] x, y,
    output wire de, hs_n, vs_n, vblank_start
);
    assign de = x < 720 && y < 576;
    assign hs_n = !(x >= 732 && x < 796);
    assign vs_n = !(y >= 581 && y < 586);
    assign vblank_start = x == 0 && y == 576;
    always_ff @(posedge clk) begin
        if (reset) begin x<=0;y<=0; end
        else if(tick && x==863) begin
            x<=0;
            if(y==624)y<=0;else y<=y+1'b1;
        end else if(tick)x<=x+1'b1;
    end
endmodule
