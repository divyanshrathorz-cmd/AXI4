`timescale 1ns/1ps

module axi4_lite_slave_tb;

    reg ACLK;
    reg ARESETn;

    reg  [31:0] AWADDR;
    reg         AWVALID;
    wire        AWREADY;

    reg  [31:0] WDATA;
    reg  [3:0]  WSTRB;
    reg         WVALID;
    wire        WREADY;

    wire [1:0]  BRESP;
    wire        BVALID;
    reg         BREADY;

    reg  [31:0] ARADDR;
    reg         ARVALID;
    wire        ARREADY;

    wire [31:0] RDATA;
    wire [1:0]  RRESP;
    wire        RVALID;
    reg         RREADY;

    integer errors;

    axi4_lite_slave dut (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .AWADDR(AWADDR),
        .AWVALID(AWVALID),
        .AWREADY(AWREADY),

        .WDATA(WDATA),
        .WSTRB(WSTRB),
        .WVALID(WVALID),
        .WREADY(WREADY),

        .BRESP(BRESP),
        .BVALID(BVALID),
        .BREADY(BREADY),

        .ARADDR(ARADDR),
        .ARVALID(ARVALID),
        .ARREADY(ARREADY),

        .RDATA(RDATA),
        .RRESP(RRESP),
        .RVALID(RVALID),
        .RREADY(RREADY)
    );

    // 100 MHz clock
    initial begin
        ACLK = 1'b0;
        forever #5 ACLK = ~ACLK;
    end

    // Send only the write-address channel.
    task send_aw;
        input [31:0] address;
        begin
            @(negedge ACLK);
            AWADDR  = address;
            AWVALID = 1'b1;

            while (AWREADY !== 1'b1)
                @(negedge ACLK);

            @(posedge ACLK);
            @(negedge ACLK);
            AWVALID = 1'b0;
        end
    endtask

    // Send only the write-data channel.
    task send_w;
        input [31:0] data;
        input [3:0] strobe;
        begin
            @(negedge ACLK);
            WDATA  = data;
            WSTRB  = strobe;
            WVALID = 1'b1;

            while (WREADY !== 1'b1)
                @(negedge ACLK);

            @(posedge ACLK);
            @(negedge ACLK);
            WVALID = 1'b0;
        end
    endtask

    // Wait for and accept the write response.
    task check_bresp;
        input [1:0] expected_resp;
        begin
            wait (BVALID === 1'b1);
            #1;
            if (BRESP !== expected_resp) begin
                $display("ERROR: BRESP expected %b, got %b at time %0t",
                         expected_resp, BRESP, $time);
                errors = errors + 1;
            end else begin
                $display("PASS: BRESP = %b", BRESP);
            end

            @(negedge ACLK);
            BREADY = 1'b1;
            @(posedge ACLK);
            @(negedge ACLK);
            BREADY = 1'b0;
        end
    endtask

    // Perform a read and check both response and data.
    task read_and_check;
        input [31:0] address;
        input [31:0] expected_data;
        input [1:0]  expected_resp;
        begin
            @(negedge ACLK);
            ARADDR  = address;
            ARVALID = 1'b1;

            while (ARREADY !== 1'b1)
                @(negedge ACLK);

            @(posedge ACLK);
            @(negedge ACLK);
            ARVALID = 1'b0;

            // Keep RREADY low while checking that the response is available.
            wait (RVALID === 1'b1);
            #1;
            if (RDATA !== expected_data) begin
                $display("ERROR: Read address %h: expected data %h, got %h",
                         address, expected_data, RDATA);
                errors = errors + 1;
            end else begin
                $display("PASS: Read address %h returned %h", address, RDATA);
            end

            if (RRESP !== expected_resp) begin
                $display("ERROR: Read address %h: expected RRESP %b, got %b",
                         address, expected_resp, RRESP);
                errors = errors + 1;
            end else begin
                $display("PASS: RRESP = %b", RRESP);
            end

            @(negedge ACLK);
            RREADY = 1'b1;
            @(posedge ACLK);
            @(negedge ACLK);
            RREADY = 1'b0;
        end
    endtask

    initial begin
        errors = 0;

        ARESETn = 1'b0;

        AWADDR  = 32'b0;
        AWVALID = 1'b0;
        WDATA   = 32'b0;
        WSTRB   = 4'b0;
        WVALID  = 1'b0;
        BREADY  = 1'b0;

        ARADDR  = 32'b0;
        ARVALID = 1'b0;
        RREADY  = 1'b0;

        // Apply reset for several clock cycles.
        repeat (3) @(posedge ACLK);
        @(negedge ACLK);
        ARESETn = 1'b1;

        $display("\n--- Test 1: Write and read all four registers ---");

        // Address first, then data.
        send_aw(32'h0000_0000);
        send_w (32'h1234_5678, 4'b1111);
        check_bresp(2'b00);
        read_and_check(32'h0000_0000, 32'h1234_5678, 2'b00);

        // Data first, then address. This checks independent AW/W arrival.
        send_w (32'hA5A5_5A5A, 4'b1111);
        send_aw(32'h0000_0004);
        check_bresp(2'b00);
        read_and_check(32'h0000_0004, 32'hA5A5_5A5A, 2'b00);

        // Address and data are sent in the opposite order again.
        send_aw(32'h0000_0008);
        send_w (32'h0F0F_F0F0, 4'b1111);
        check_bresp(2'b00);
        read_and_check(32'h0000_0008, 32'h0F0F_F0F0, 2'b00);

        send_w (32'h55AA_33CC, 4'b1111);
        send_aw(32'h0000_000C);
        check_bresp(2'b00);
        read_and_check(32'h0000_000C, 32'h55AA_33CC, 2'b00);

        $display("\n--- Test 2: Byte-strobe partial write ---");

        // Start with 0xAABBCCDD, then update byte 0 and byte 2 only.
        send_aw(32'h0000_0000);
        send_w (32'hAABB_CCDD, 4'b1111);
        check_bresp(2'b00);

        send_w (32'h1122_3344, 4'b0101);
        send_aw(32'h0000_0000);
        check_bresp(2'b00);
        read_and_check(32'h0000_0000, 32'hAA22_CC44, 2'b00);

        $display("\n--- Test 3: Invalid write address ---");

        send_aw(32'h0000_0010);
        send_w (32'hDEAD_BEEF, 4'b1111);
        check_bresp(2'b10);

        $display("\n--- Test 4: Invalid and unaligned read addresses ---");

        read_and_check(32'h0000_0010, 32'hDEAD_BEEF, 2'b10);
        read_and_check(32'h0000_0001, 32'hDEAD_BEEF, 2'b10);

        $display("\n--- Test 5: Read response backpressure ---");

        // read_and_check holds RREADY low until after checking RVALID and RDATA.
        read_and_check(32'h0000_0004, 32'hA5A5_5A5A, 2'b00);

        if (errors == 0)
            $display("\nALL TESTS PASSED.");
        else
            $display("\nTESTS FINISHED WITH %0d ERROR(S).", errors);

        #20;
        $finish;
    end

    // Global timeout prevents a hung testbench from running forever.
    initial begin
        #100000;
        $display("ERROR: Testbench timeout.");
        $finish;
    end

endmodule
