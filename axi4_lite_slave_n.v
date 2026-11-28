module axi4_lite_slave #(
    parameter AW = 32,
    parameter DW = 32
) (
    input  wire              ACLK,
    input  wire              ARESETn,

    // Write address channel
    input  wire [AW-1:0]     AWADDR,
    input  wire              AWVALID,
    output wire              AWREADY,

    // Write data channel
    input  wire [DW-1:0]     WDATA,
    input  wire [DW/8-1:0]   WSTRB,
    input  wire              WVALID,
    output wire              WREADY,

    // Write response channel
    output reg  [1:0]        BRESP,
    output reg               BVALID,
    input  wire              BREADY,

    // Read address channel
    input  wire [AW-1:0]     ARADDR,
    input  wire              ARVALID,
    output wire              ARREADY,

    // Read data channel
    output reg  [DW-1:0]     RDATA,
    output reg  [1:0]        RRESP,
    output reg               RVALID,
    input  wire              RREADY
);

    // This implementation uses a 32-bit data bus and four 32-bit registers.
    // AW must be at least 4 bits and DW must be 32 bits.
    reg [DW-1:0] regs [0:3];

    // The AXI4-Lite write address and write data channels are independent.
    // These registers hold whichever channel arrives first.
    reg              aw_pending;
    reg              w_pending;
    reg [AW-1:0]     aw_addr_lat;
    reg [DW-1:0]     w_data_lat;
    reg [DW/8-1:0]   w_strb_lat;

    integer i;
    integer byte_index;

    // Accept one write address/data pair while no write response is pending.
    assign AWREADY = ARESETn && !aw_pending && !BVALID;
    assign WREADY  = ARESETn && !w_pending  && !BVALID;

    // Accept a new read address only when the previous read response is complete.
    assign ARREADY = ARESETn && !RVALID;

    // Select stored values when a channel arrived in an earlier cycle;
    // otherwise use the value being transferred in the current cycle.
    wire [AW-1:0] write_addr;
    wire [DW-1:0] write_data;
    wire [DW/8-1:0] write_strb;

    assign write_addr = aw_pending ? aw_addr_lat : AWADDR;
    assign write_data = w_pending  ? w_data_lat  : WDATA;
    assign write_strb = w_pending  ? w_strb_lat  : WSTRB;

    // Write channel and register bank
    always @(posedge ACLK) begin
        if (!ARESETn) begin
            aw_pending <= 1'b0;
            w_pending  <= 1'b0;
            aw_addr_lat <= {AW{1'b0}};
            w_data_lat  <= {DW{1'b0}};
            w_strb_lat  <= {(DW/8){1'b0}};
            BVALID <= 1'b0;
            BRESP  <= 2'b00;

            for (i = 0; i < 4; i = i + 1)
                regs[i] <= {DW{1'b0}};
        end else begin
            // Complete an outstanding write response.
            if (BVALID && BREADY)
                BVALID <= 1'b0;

            // Capture the write address handshake.
            if (AWVALID && AWREADY) begin
                aw_addr_lat <= AWADDR;
                aw_pending <= 1'b1;
            end

            // Capture the write data handshake.
            if (WVALID && WREADY) begin
                w_data_lat <= WDATA;
                w_strb_lat <= WSTRB;
                w_pending <= 1'b1;
            end

            // Execute the write only after both independent channels arrive.
            if (!BVALID &&
                (aw_pending || (AWVALID && AWREADY)) &&
                (w_pending  || (WVALID  && WREADY))) begin

                // Valid register addresses are 0x00, 0x04, 0x08 and 0x0C.
                if ((write_addr[AW-1:4] == {(AW-4){1'b0}}) &&
                    (write_addr[1:0] == 2'b00)) begin

                    for (byte_index = 0; byte_index < DW/8; byte_index = byte_index + 1) begin
                        if (write_strb[byte_index])
                            regs[write_addr[3:2]][byte_index*8 +: 8]
                                <= write_data[byte_index*8 +: 8];
                    end

                    BRESP <= 2'b00; // OKAY
                end else begin
                    BRESP <= 2'b10; // SLVERR
                end

                // Both parts of this write transaction have now been consumed.
                aw_pending <= 1'b0;
                w_pending  <= 1'b0;
                BVALID <= 1'b1;
            end
        end
    end

    // Read channel
    always @(posedge ACLK) begin
        if (!ARESETn) begin
            RVALID <= 1'b0;
            RDATA  <= {DW{1'b0}};
            RRESP  <= 2'b00;
        end else begin
            // Hold RVALID, RDATA and RRESP until the master accepts the response.
            if (RVALID && RREADY)
                RVALID <= 1'b0;

            // A new read is accepted only when no previous response is pending.
            if (ARVALID && ARREADY) begin
                if ((ARADDR[AW-1:4] == {(AW-4){1'b0}}) &&
                    (ARADDR[1:0] == 2'b00)) begin
                    RDATA <= regs[ARADDR[3:2]];
                    RRESP <= 2'b00; // OKAY
                end else begin
                    RDATA <= 32'hDEAD_BEEF;
                    RRESP <= 2'b10; // SLVERR
                end

                RVALID <= 1'b1;
            end
        end
    end

endmodule
