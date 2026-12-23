// Tang Primer 20K Dock (GW2A-18C) with the onboard USB3317.
//
//   led[0] : USB root port attached
//   led[1] : Full-Speed (12 Mbps) indicator
//   led[2] : Any USB device enumerated (|dev_connected)
//   led[3] : Keyboard / Mouse report activity (150 ms pulse stretch)
//   led[4] : Gamepad / XInput report activity (150 ms pulse stretch)
//   led[5] : USB-MIDI activity pulse OR conerr

`default_nettype none

module usb_hid_host_primer20k (
    input  wire       sys_clk,
    input  wire       sys_rst_n,
    input  wire       ulpi_clk,
    input  wire       ulpi_dir,
    input  wire       ulpi_nxt,
    output wire       ulpi_stp,
    output wire       ulpi_rst_n,
    inout  wire [7:0] ulpi_data,
    input  wire       UART_RXD,
    output wire       UART_TXD,
    output wire [5:0] led
);
    wire clk_48m, pll_lock;
    rPLL #(
        .DEVICE("GW2A-18C"), 
        .FCLKIN("27"),
        .IDIV_SEL(8), 
        .FBDIV_SEL(15), 
        .ODIV_SEL(16)
    ) pll (
        .CLKIN(sys_clk),
        .CLKOUT(clk_48m),
        .LOCK(pll_lock),
        .RESET(1'b0),
        .RESET_P(1'b0),
        .CLKFB(1'b0),
        .FBDSEL(6'd0),
        .IDSEL(6'd0),
        .ODSEL(6'd0),
        .PSDA(4'd0),
        .DUTYDA(4'd0),
        .FDLY(4'd0)
    );

    reg [15:0] por_cnt = 16'd0;
    always @(posedge clk_48m) begin
        if (!pll_lock || !sys_rst_n)
            por_cnt <= 16'd0;
        else if (!por_cnt[15])
            por_cnt <= por_cnt + 16'd1;
    end
    wire rst_n = por_cnt[15];
    
    // Bidirectional USB pins
    wire usb_dp_o, usb_dm_o, usb_oe;
    wire usb_dp_i, usb_dm_i;

    // Host core outputs
    wire [3:0]  dev_connected;
    wire [2:0]  dev_type;
    wire [1:0]  dev_idx;
    wire        root_attached, dev_fs, conerr;

    wire        kbd_report;
    wire [7:0]  kbd_modifiers, kbd_key1, kbd_key2, kbd_key3, kbd_key4, kbd_key5, kbd_key6;

    wire        mouse_report;
    wire [7:0]  mouse_btn;
    wire signed [11:0] mouse_dx, mouse_dy;
    wire signed [7:0]  mouse_wheel;

    wire        pad_report;
    wire [3:0]  pad_dpad;
    wire [11:0] pad_btns;
    wire signed [7:0] pad_lx, pad_ly, pad_rx, pad_ry;
    wire [7:0]  pad_lt, pad_rt;

    wire        midi_valid;
    wire [31:0] midi_pkt;

    assign ulpi_rst_n = rst_n;

    usb3317 u_phy (
        .clk_48m       (clk_48m), 
        .rst_n         (ulpi_rst_n),
        .ulpi_clk      (ulpi_clk), 
        .ulpi_dir      (ulpi_dir), 
        .ulpi_nxt      (ulpi_nxt),
        .ulpi_stp      (ulpi_stp), 
        .ulpi_data     (ulpi_data),
        .root_attached (root_attached), 
        .dev_fs        (dev_fs),
        .usb_dp_i      (usb_dp_i), 
        .usb_dm_i      (usb_dm_i), 
        .usb_dp_o      (usb_dp_o), 
        .usb_dm_o      (usb_dm_o), 
        .usb_oe        (usb_oe)
    );

    usb_hid_host #(
        .MINIMAL         (1'b0),
        .BRAM_KB         (8),
        .CPU_W           (1),
        .COMPRESSED      (1'b1),
        .ENABLE_KBD      (1'b1),
        .ENABLE_MOUSE    (1'b1),
        .ENABLE_GAMEPAD  (1'b1),
        .ENABLE_RUMBLE   (1'b1),
        .ENABLE_MIDI     (1'b1),
        .ENABLE_HUB_PRE  (1'b1),
        .ENABLE_UART_DBG (1'b1),
        .DBG_BAUD        (115_200),
        .INIT_HEX        ("build/fw.hex")
    ) u_host (
        .usbclk        (clk_48m),
        .usbrst_n      (rst_n),
        .usb_dp_i      (usb_dp_i),
        .usb_dm_i      (usb_dm_i),
        .usb_dp_o      (usb_dp_o),
        .usb_dm_o      (usb_dm_o),
        .usb_oe        (usb_oe),
        .dev_connected (dev_connected),
        .dev_type      (dev_type),
        .dev_idx       (dev_idx),
        .root_attached (root_attached),
        .dev_fs        (dev_fs),
        .conerr        (conerr),
        .kbd_report    (kbd_report),
        .kbd_modifiers (kbd_modifiers),
        .kbd_key1      (kbd_key1),
        .kbd_key2      (kbd_key2),
        .kbd_key3      (kbd_key3),
        .kbd_key4      (kbd_key4),
        .kbd_key5      (kbd_key5),
        .kbd_key6      (kbd_key6),
        .mouse_report  (mouse_report),
        .mouse_btn     (mouse_btn),
        .mouse_dx      (mouse_dx),
        .mouse_dy      (mouse_dy),
        .mouse_wheel   (mouse_wheel),
        .pad_report    (pad_report),
        .pad_dpad      (pad_dpad),
        .pad_btns      (pad_btns),
        .pad_lx        (pad_lx),
        .pad_ly        (pad_ly),
        .pad_rx        (pad_rx),
        .pad_ry        (pad_ry),
        .pad_lt        (pad_lt),
        .pad_rt        (pad_rt),
        .pad_rumble    (16'd0),
        .midi_valid    (midi_valid),
        .midi_pkt      (midi_pkt),
        .dbg_uart_tx   (UART_TXD)
    );

    // Heartbeat & ~130 ms LED activity pulse stretchers (4x 2-bit counters ticked by hb_cnt[20:0]==0)
    reg [24:0] hb_cnt = 25'd0;
    wire       led_tick = (hb_cnt[20:0] == 21'd0); // ~22.9 Hz (43.7 ms/tick)
    reg [1:0]  kbd_led  = 2'd0;
    reg [1:0]  mse_led  = 2'd0;
    reg [1:0]  pad_led  = 2'd0;
    reg [1:0]  midi_led = 2'd0;

    always @(posedge clk_48m) begin
        hb_cnt <= hb_cnt + 25'd1;
        if (kbd_report)                      kbd_led  <= 2'd3;
        else if (led_tick && kbd_led != 0)   kbd_led  <= kbd_led - 2'd1;

        if (mouse_report)                    mse_led  <= 2'd3;
        else if (led_tick && mse_led != 0)   mse_led  <= mse_led - 2'd1;

        if (pad_report)                      pad_led  <= 2'd3;
        else if (led_tick && pad_led != 0)   pad_led  <= pad_led - 2'd1;

        if (midi_valid)                      midi_led <= 2'd3;
        else if (led_tick && midi_led != 0)  midi_led <= midi_led - 2'd1;
    end

    assign led[0] = ~root_attached;
    assign led[1] = ~(root_attached & dev_fs);
    assign led[2] = ~(|dev_connected);
    assign led[3] = ~((|kbd_led) | (|mse_led));
    assign led[4] = ~(|pad_led);
    assign led[5] = ~((|midi_led) | conerr);

endmodule
`default_nettype wire
