// MT48LC4M16A2P-75, 108 MHz, sequential BL8, CL3. Word addresses.
// A request covers 1..8 bursts in a single 256-word row, starting on an 8-word boundary.
// Commands and writes are sampled by the memory on its rising edge. Read data is
// consumed one controller cycle after the SDRAM launches each word (CL3 + tAC).
module sdram_stream (
    input wire clk, reset,
    input wire req, write_req,
    input wire [21:0] address,
    input wire [2:0] bursts_minus_one,
    output wire ready, output reg initialized,
    input wire [15:0] write_data, output wire write_take,
    output wire [15:0] read_data, output wire read_valid,
    output reg done,
    output reg [11:0] sdram_a, output reg [1:0] sdram_ba,
    output wire sdram_cke, sdram_cs_n, sdram_ras_n, sdram_cas_n, sdram_we_n,
    output wire [1:0] sdram_dqm, inout wire [15:0] sdram_dq
);
    localparam [2:0] NOP=3'b111, PRE=3'b010, REFRESH=3'b001, MODE=3'b000,
                     ACT=3'b011, WRITE=3'b100, READ=3'b101;
    typedef enum logic [3:0] {POWER_WAIT, INIT_PRE, INIT_REFRESH, INIT_MODE,
                     WAIT_CYCLES, IDLE, ACTIVATE, STREAM, RECOVER, PERIODIC_REFRESH} state_t;
    state_t state, after_wait;
    reg [14:0] power_count;
    reg [3:0] wait_count;
    reg [10:0] refresh_age;
    reg second_refresh, writing;
    reg [21:0] base;
    reg [6:0] cycle_count, word_count;
    reg [2:0] command;
    wire burst_start = cycle_count < word_count && cycle_count[2:0] == 3'b000;
    wire refresh_due = refresh_age >= 11'd1511; // 14 us, with headroom for one in-flight request.
    assign ready = state == IDLE && !refresh_due;
    assign write_take = state == STREAM && writing && cycle_count < word_count;
    assign read_valid = state == STREAM && !writing && cycle_count >= 4
                        && cycle_count < word_count + 7'd4;
    assign read_data = sdram_dq;
    assign sdram_dq = write_take ? write_data : 16'bz;
    assign sdram_cke = !reset;
    assign sdram_cs_n = 1'b0;
    assign {sdram_ras_n,sdram_cas_n,sdram_we_n} = command;
    assign sdram_dqm = initialized ? 2'b00 : 2'b11;

    always_comb begin
        command=NOP; sdram_a=0; sdram_ba=base[9:8];
        case (state)
            INIT_PRE: begin command=PRE; sdram_a[10]=1; end
            INIT_REFRESH, PERIODIC_REFRESH: command=REFRESH;
            INIT_MODE: begin command=MODE; sdram_ba=0; sdram_a=12'h033; end
            ACTIVATE: begin command=ACT; sdram_a=base[21:10]; end
            STREAM: if (burst_start) begin
                command=writing ? WRITE : READ;
                sdram_a[7:0]=base[7:0]+cycle_count;
                sdram_a[10]=(cycle_count+7'd8==word_count); // auto-precharge final burst
            end
            default: ;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            state<=POWER_WAIT; after_wait<=IDLE; power_count<=0; wait_count<=0;
            refresh_age<=0; second_refresh<=0; initialized<=0; done<=0;
            cycle_count<=0; word_count<=0; writing<=0; base<=0;
        end else begin
            done<=0;
            if (initialized && refresh_age != 11'h7ff) refresh_age<=refresh_age+1'b1;
            case (state)
                POWER_WAIT: if (power_count==21599) state<=INIT_PRE; // 200 us
                            else power_count<=power_count+1'b1;
                INIT_PRE: begin state<=WAIT_CYCLES; wait_count<=2; after_wait<=INIT_REFRESH; end
                INIT_REFRESH: begin
                    state<=WAIT_CYCLES;wait_count<=7;
                    after_wait<=second_refresh ? INIT_MODE : INIT_REFRESH;
                    second_refresh<=1;
                end
                INIT_MODE: begin state<=WAIT_CYCLES;wait_count<=2;after_wait<=IDLE;end
                WAIT_CYCLES: if (wait_count==1) state<=after_wait; else wait_count<=wait_count-1'b1;
                IDLE: begin
                    initialized<=1;
                    if (refresh_due) state<=PERIODIC_REFRESH;
                    else if (req) begin
                        writing<=write_req; base<=address;
                        word_count<=({4'b0,bursts_minus_one}+7'd1)<<3;
                        cycle_count<=0; state<=ACTIVATE;
                    end
                end
                ACTIVATE: begin state<=WAIT_CYCLES;wait_count<=2;after_wait<=STREAM;end
                STREAM: begin
                    cycle_count<=cycle_count+1'b1;
                    if (cycle_count==(writing ? word_count-7'd1 : word_count+7'd3)) begin
                        state<=RECOVER;
                        // tWR, tRP and command turnaround, also at the shortest transfer.
                        wait_count<=5;
                    end
                end
                RECOVER: if (wait_count==1) begin done<=1;state<=IDLE;end
                         else wait_count<=wait_count-1'b1;
                PERIODIC_REFRESH: begin
                    refresh_age<=0;state<=WAIT_CYCLES;wait_count<=7;after_wait<=IDLE;
                end
                default: state<=POWER_WAIT;
            endcase
        end
    end
endmodule
