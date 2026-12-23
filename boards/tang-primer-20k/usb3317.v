`default_nettype none

module usb3317 (
    input  wire       clk_48m,
    input  wire       rst_n,
    input  wire       ulpi_clk,
    input  wire       ulpi_dir,
    input  wire       ulpi_nxt,
    output wire       ulpi_stp,
    inout  wire [7:0] ulpi_data,

    input  wire       root_attached,
    input  wire       dev_fs,
    output wire       usb_dp_i,
    output wire       usb_dm_i,
    input  wire       usb_dp_o,
    input  wire       usb_dm_o,
    input  wire       usb_oe
);
    reg [2:0] reset_sync = 0;
    reg [1:0] ls_sync = 0;
    reg       dir_q = 1;
    always @(posedge ulpi_clk or negedge rst_n) begin
        if (!rst_n) begin
            reset_sync <= 0;
            ls_sync    <= 0;
            dir_q      <= 1;
        end else begin
            reset_sync <= {reset_sync[1:0], 1'b1};
            ls_sync    <= {ls_sync[0], root_attached && !dev_fs};
            dir_q      <= !reset_sync[1] || ulpi_dir;
        end
    end

    localparam [2:0] IDLE = 0, CMD = 1, DATA = 2, STOP = 3,
                     ENTER = 4, SERIAL = 5, EXIT = 6;
    reg [2:0] state;
    reg [1:0] step;
    reg [2:0] settle;
    reg       low_speed;
    reg [7:0] data_out;

    reg [15:0] config_word;
    always @* begin
        case (step)
            0: config_word = 16'h8a26; // OTG Control: drive VBUS, both pulldowns
            1: config_word = 16'h8708; // Keep CLKOUT running in serial mode
            2: config_word = low_speed ? 16'h8446 : 16'h8445; // TermSelect, LS/FS
            3: config_word = 16'h8709; // 6-pin serial mode, ClockSuspendM
        endcase
    end

    always @(posedge ulpi_clk) begin
        if (!reset_sync[2]) begin
            state     <= IDLE;
            step      <= 0;
            settle    <= 0;
            low_speed <= 0;
            data_out  <= 0;
        end else begin
            case (state)
                IDLE: if (!ulpi_dir && !dir_q) begin
                    data_out <= config_word[15:8];
                    state    <= CMD;
                end
                CMD, DATA: begin
                    if (ulpi_dir) begin
                        data_out <= 0;
                        state    <= IDLE;
                    end else if (ulpi_nxt) begin
                        data_out <= (state == CMD) ? config_word[7:0] : 8'd0;
                        state    <= (state == CMD) ? DATA : STOP;
                    end
                end
                STOP: begin
                    if (step == 3) begin
                        settle <= 0;
                        state  <= ENTER;
                    end else begin
                        step  <= step + 1'b1;
                        state <= IDLE;
                    end
                end
                ENTER: begin
                    if (!ulpi_dir)    settle <= 0;
                    else if (&settle) state <= SERIAL;
                    else              settle <= settle + 1'b1;
                end
                SERIAL: if (ls_sync[1] != low_speed) begin
                    low_speed <= ls_sync[1];
                    state     <= EXIT;
                end
                EXIT: if (!ulpi_dir) begin
                    step  <= 2;
                    state <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end

    reg [2:0] tx;
    always @(posedge clk_48m)
        tx <= {!(usb_dp_o || usb_dm_o), usb_dp_o, usb_oe};

    wire serial = reset_sync[2] && (state == SERIAL);
    wire drive = !ulpi_dir && !dir_q;
    assign ulpi_stp       = !reset_sync[2] || (state == STOP) || (state == EXIT);
    assign ulpi_data[7:3] = drive ? data_out[7:3] : 5'bz;
    assign ulpi_data[2:0] = serial ? tx : drive ? data_out[2:0] : 3'bz;

    assign usb_dp_i = serial ? ulpi_data[4] : root_attached && dev_fs;
    assign usb_dm_i = serial ? ulpi_data[5] : root_attached && !dev_fs;
endmodule
`default_nettype wire
