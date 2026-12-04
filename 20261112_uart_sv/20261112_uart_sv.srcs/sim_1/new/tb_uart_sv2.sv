`timescale 1ns / 1ps
parameter INTERVAL_RANGE = 100_000_000 / (9600 * 100);

// Coverage
interface uart_interface (
    input clk
);
    logic       rst;
    logic       tx_start;
    logic [7:0] tx_data;
    logic [31:0] interval;  // TB 전용: driver가 적용한 tx_start 간격 (DUT에는 연결 안 함)
    logic       tx_busy;
    logic       tx;
endinterface

class transaction;
    // input
    bit                     rst;
    bit                     tx_start;
    rand logic        [7:0] tx_data;

    rand int unsigned       interval;  // tx start interval

    // error check bit
    bit                     start_bit_error;
    bit                     stop_bit_error;
    bit                     frame_time_error;

    // output
    logic                   tx_busy;
    logic                   tx;

    constraint interval_range {interval < INTERVAL_RANGE;}

    function debug_print(string name);
        $display(
            "%t : [%s] rst = %d, tx_start = %d, tx_data = %d, interval = %d, tx_busy = %d, tx = %d",
            $time, name, rst, tx_start, tx_data, interval, tx_busy, tx);
    endfunction
endclass

class generator;
    transaction            tr;
    event                  gen_next_evt;
    mailbox #(transaction) gen2drv_mbox;

    function new(mailbox#(transaction) gen2drv_mbox, event gen_next_evt);
        this.gen2drv_mbox = gen2drv_mbox;
        this.gen_next_evt = gen_next_evt;
    endfunction

    task run(int run_count);
        repeat (run_count) begin
            tr = new;
            tr.randomize();
            tr.rst = 0;
            tr.tx_start = 0;
            gen2drv_mbox.put(tr);
            tr.debug_print("GEN");
            @(gen_next_evt);
        end
    endtask
endclass

class driver;
    transaction            tr;
    mailbox #(transaction) gen2drv_mbox;
    virtual uart_interface uart_interface_virtual;

    function new(mailbox#(transaction) gen2drv_mbox,
                 virtual uart_interface uart_interface_virtual);
        this.gen2drv_mbox           = gen2drv_mbox;
        this.uart_interface_virtual = uart_interface_virtual;
    endfunction

    int busy_check_count = 0;

    task reset();
        uart_interface_virtual.rst      = 1;
        uart_interface_virtual.tx_data  = 0;
        uart_interface_virtual.interval = 0;
        uart_interface_virtual.tx_start = 0;
        repeat (2) @(negedge uart_interface_virtual.clk);
        uart_interface_virtual.rst = 0;
    endtask

    task run();
        forever begin
            @(negedge uart_interface_virtual.clk);
            busy_check_count = 0;
            gen2drv_mbox.get(tr);

            while (uart_interface_virtual.tx_busy) begin
                @(negedge uart_interface_virtual.clk);
                busy_check_count++;

                if (busy_check_count > (100_000_000 / 9600) * 10) begin
                    $display("tx_busy high too long");
                    break;
                end
            end

            if (!uart_interface_virtual.tx_busy) begin
                // interval = 0 인 경우 문제가 발생함
                repeat (tr.interval + 1) @(negedge uart_interface_virtual.clk);
                uart_interface_virtual.rst      = 0;
                uart_interface_virtual.tx_start = 1;
                uart_interface_virtual.tx_data  = tr.tx_data;
                uart_interface_virtual.interval = tr.interval;

                @(negedge uart_interface_virtual.clk);

                uart_interface_virtual.tx_start = 0;
                uart_interface_virtual.tx_data  = 8'bxx;
            end
        end
    endtask
endclass

class monitor;
    transaction            tr_in;
    transaction            tr_out;
    mailbox #(transaction) mon2scb_mbox_in;
    mailbox #(transaction) mon2scb_mbox_out;
    virtual uart_interface uart_interface_virtual;

    function new(mailbox#(transaction) mon2scb_mbox_in,
                 mailbox#(transaction) mon2scb_mbox_out,
                 virtual uart_interface uart_interface_virtual);
        this.mon2scb_mbox_in        = mon2scb_mbox_in;
        this.mon2scb_mbox_out       = mon2scb_mbox_out;
        this.uart_interface_virtual = uart_interface_virtual;
    endfunction

    localparam BAUD_TIME = (100_000_000 / 9600) * 10;
    time start_time;
    time current_time;
    time frame_start_time;
    time frame_end_time;

    task uart_receive(output logic [7:0] receive_data);
        // @(posedge uart_interface_virtual.clk);
        // @(negedge uart_interface_virtual.tx);

        // start bit error checker
        @(!uart_interface_virtual.tx);
        start_time       = $time;
        frame_start_time = start_time;
        current_time     = start_time;

        while ( uart_interface_virtual.tx == 0 && (current_time - start_time) <= BAUD_TIME ) begin
            @(posedge uart_interface_virtual.clk);
            current_time = $time;
        end
        $display("START BIT TIME : %tns", (current_time - start_time) / 1000);
        if ((current_time - start_time) >= (BAUD_TIME * 15 / 16)) begin
            tr_out.start_bit_error = 0;
        end else begin
            tr_out.start_bit_error = 1;
        end

        // #(BAUD_TIME / 2);

        // DATA STATE START
        for (int i = 0; i < 8; i++) begin
            #(BAUD_TIME / 2);
            receive_data[i] = uart_interface_virtual.tx;
            #(BAUD_TIME / 2);
        end
        // #(BAUD_TIME);
        // #(BAUD_TIME / 2);

        // wait before STOP state
        start_time   = $time;
        current_time = start_time;
        while (uart_interface_virtual.tx == 0 && (current_time - start_time) <= BAUD_TIME/2) begin
            @(posedge uart_interface_virtual.clk);
            current_time = $time;
        end

        if ((current_time - start_time) >= (BAUD_TIME / 2)) begin
            tr_out.stop_bit_error = 1;
        end else begin
            // stop bit error checker
            start_time   = $time;
            current_time = start_time;
            while ( uart_interface_virtual.tx == 1 && (current_time - start_time) <= BAUD_TIME && (uart_interface_virtual.tx_busy == 1)) begin
                @(posedge uart_interface_virtual.clk);
                current_time = $time;
            end
            $display("END BIT TIME : %tns", (current_time - start_time) / 1000);
            if ((current_time - start_time) >= (BAUD_TIME * 15 / 16)) begin
                tr_out.stop_bit_error = 0;
            end else begin
                tr_out.stop_bit_error = 1;
            end
        end

        // frame time check
        frame_end_time = $time;
        $display("FRAME TIME : %tns",
                 (frame_end_time - frame_start_time) / 1000);
        if ((frame_end_time - frame_start_time >= (BAUD_TIME * 9.5)) && (frame_end_time - frame_start_time <= (BAUD_TIME * 10.5))) begin
            tr_out.frame_time_error = 0;
        end else begin
            tr_out.frame_time_error = 1;
        end
    endtask

    task run();
        forever begin
            // 1. check start == 1
            @(posedge uart_interface_virtual.clk);
            while (!uart_interface_virtual.tx_start) begin
                @(posedge uart_interface_virtual.clk);
            end

            // 2. mon2scb_mbox_in put
            tr_in         = new;
            tr_in.tx_data = uart_interface_virtual.tx_data;
            tr_in.interval = uart_interface_virtual.interval;
            // tr_in.rx       = uart_interface_virtual.rx;
            // tr_in.tx_start = uart_interface_virtual.tx_start;
            // tr_in.tx       = uart_interface_virtual.tx;
            // tr_in.tx_busy  = uart_interface_virtual.tx_busy;
            mon2scb_mbox_in.put(tr_in);
            tr_in.debug_print("MON tr_in");

            // 3. baud_time * 10 , mon2scb_mbox_out put
            tr_out = new;
            uart_receive(tr_out.tx_data);
            tr_out.rst     = uart_interface_virtual.rst;
            tr_out.tx      = uart_interface_virtual.tx;
            tr_out.tx_busy = uart_interface_virtual.tx_busy;

            mon2scb_mbox_out.put(tr_out);
            tr_out.debug_print("MON tr_out");
        end
    endtask
endclass

class scoreboard;
    transaction            tr_in;
    transaction            tr_out;
    event                  gen_next_evt;
    mailbox #(transaction) mon2scb_mbox_in;
    mailbox #(transaction) mon2scb_mbox_out;

    // +++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    // COVERAGE  (생성자에서 cg_uart를 쓰므로 생성자보다 먼저 선언)
    // +++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
    covergroup cg_uart;
        cp_interval: coverpoint tr_in.interval {
            bins full[] = {[0 : INTERVAL_RANGE - 1]};
        }

        cp_tx_data: coverpoint tr_in.tx_data {
            bins full[] = {[8'h00 : 8'hFF]};
            bins corner1 = {8'h55};
            bins corner2 = {8'hAA};
        }
    endgroup

    function new(mailbox#(transaction) mon2scb_mbox_in,
                 mailbox#(transaction) mon2scb_mbox_out, event gen_next_evt);
        this.mon2scb_mbox_in  = mon2scb_mbox_in;
        this.mon2scb_mbox_out = mon2scb_mbox_out;
        this.gen_next_evt     = gen_next_evt;
        cg_uart               = new;
    endfunction

    int total_cnt         = 0;
    int tx_data_pass_cnt  = 0;
    int tx_data_fail_cnt  = 0;
    int tx_start_pass_cnt = 0;
    int tx_start_fail_cnt = 0;
    int tx_stop_pass_cnt  = 0;
    int tx_stop_fail_cnt  = 0;
    int tx_frame_pass_cnt = 0;
    int tx_frame_fail_cnt = 0;

    // 카운터 선언 (tx_frame_fail_cnt 아래)
    int interval0_cnt     = 0;  // interval = 0
    int data_55_cnt       = 0;  // tx_data = 0x55
    int data_aa_cnt       = 0;  // tx_data = 0xAA

    task run();
        forever begin
            mon2scb_mbox_in.get(tr_in);
            total_cnt++;
            tr_in.debug_print("SCB tr in");

            mon2scb_mbox_out.get(tr_out);
            tr_out.debug_print("SCB tr out");

            // TX start bit error check
            if (tr_out.start_bit_error) begin
                tx_start_fail_cnt++;
                $display("START FRAME FAIL");
            end else begin
                tx_start_pass_cnt++;
                $display("START FRAME PASS");
            end

            if (tr_in.tx_data === tr_out.tx_data) begin
                tx_data_pass_cnt++;
                $display("tx_data PASS");
            end else begin
                tx_data_fail_cnt++;
                $display("tx_data FAIL");
            end

            // TX stop bit error check
            if (tr_out.stop_bit_error) begin
                tx_stop_fail_cnt++;
                $display("STOP FRAME FAIL");
            end else begin
                tx_stop_pass_cnt++;
                $display("STOP FRAME PASS");
            end

            // TX frame bit error check
            if (tr_out.frame_time_error) begin
                tx_frame_fail_cnt++;
                $display("FRAME TIME FAIL");
            end else begin
                tx_frame_pass_cnt++;
                $display("FRAME TIME PASS");
            end

            // run() 안, cg_uart.sample(); 바로 앞
            if (tr_in.interval === 0)     interval0_cnt++;
            if (tr_in.tx_data  === 8'h55) data_55_cnt++;
            if (tr_in.tx_data  === 8'hAA) data_aa_cnt++;
            cg_uart.sample();  // tr_in(tx_data, interval) 샘플링

            ->gen_next_evt;
        end
    endtask

    // 한 줄(row) 출력용 helper
    task automatic print_row(input string name, input int pass_cnt,
                             input int fail_cnt);
        int  tot;
        real rate;
        tot  = pass_cnt + fail_cnt;
        rate = (tot == 0) ? 0.0 : (100.0 * pass_cnt) / tot;
        $display("| %-10s | %6d | %6d | %6d | %6.1f%% | %-4s |", name,
                 pass_cnt, fail_cnt, tot, rate,
                 (tot != 0 && fail_cnt == 0) ? "OK" : "NG");
    endtask

    task automatic report();
        int    total_fail;
        int    bnd_miss;
        string bnd_str;

        total_fail = tx_data_fail_cnt  + tx_start_fail_cnt
                   + tx_stop_fail_cnt  + tx_frame_fail_cnt;
        bnd_miss   = (interval0_cnt == 0) + (data_55_cnt == 0)
                   + (data_aa_cnt == 0);
        if (bnd_miss == 0) bnd_str = "ALL HIT";
        else               bnd_str = $sformatf("%0d MISSING", bnd_miss);

        $display("");
        $display("+--------------------------------------------------------+");
        $display("|                 TX VERIFICATION REPORT                 |");
        $display("+--------------------------------------------------------+");
        $display("| %-10s | %6s | %6s | %6s | %7s | %-4s |", "ITEM", "PASS",
                 "FAIL", "TOTAL", "RATE", "STAT");
        $display("+------------+--------+--------+--------+---------+------+");
        print_row("TX DATA", tx_data_pass_cnt, tx_data_fail_cnt);
        print_row("TX START", tx_start_pass_cnt, tx_start_fail_cnt);
        print_row("TX STOP", tx_stop_pass_cnt, tx_stop_fail_cnt);
        print_row("TX FRAME", tx_frame_pass_cnt, tx_frame_fail_cnt);
        $display("+------------+--------+--------+--------+---------+------+");
        $display("| Total transactions : %-33d |", total_cnt);
        $display(
            "| Result             : %-33s |",
            (total_fail == 0 && total_cnt != 0) ? "*** ALL PASSED ***" : "!!! FAILED !!!");
        $display("+--------------------------------------------------------+");
        $display("|                    COVERAGE REPORT                     |");
        $display("+--------------------------------------------------------+");
        $display("| %-18s : %-33s |", "Cov total",
                 $sformatf("%5.1f %%", cg_uart.get_coverage()));
        $display("| %-18s : %-33s |", "Cov interval",
                 $sformatf("%5.1f %%", cg_uart.cp_interval.get_coverage()));
        $display("| %-18s : %-33s |", "Cov tx_data",
                 $sformatf("%5.1f %%", cg_uart.cp_tx_data.get_coverage()));
        $display("+----------------------------------------+--------+------+");
        $display("| %-38s | %6s | %-4s |", "BOUNDARY CASE", "HITS", "STAT");
        $display("+----------------------------------------+--------+------+");
        $display("| %-38s | %6d | %-4s |", "interval = 0", interval0_cnt,
                 (interval0_cnt > 0) ? "HIT" : "MISS");
        $display("| %-38s | %6d | %-4s |", "tx_data = 0x55 (start!=D0, stop!=D7)",
                 data_55_cnt, (data_55_cnt > 0) ? "HIT" : "MISS");
        $display("| %-38s | %6d | %-4s |", "tx_data = 0xAA (start==D0, stop==D7)",
                 data_aa_cnt, (data_aa_cnt > 0) ? "HIT" : "MISS");
        $display("+----------------------------------------+--------+------+");
        $display("| %-18s : %-33s |", "Boundary", bnd_str);
        $display("+--------------------------------------------------------+");
        $display("");
    endtask
endclass

class environment;
    generator              gen;
    driver                 drv;
    monitor                mon;
    scoreboard             scb;

    mailbox #(transaction) gen2drv_mbox;
    mailbox #(transaction) mon2scb_mbox_in;
    mailbox #(transaction) mon2scb_mbox_out;

    event                  gen_next_evt;

    function new(virtual uart_interface uart_interface_virtual);
        gen2drv_mbox = new;
        mon2scb_mbox_in = new;
        mon2scb_mbox_out = new;

        gen = new(gen2drv_mbox, gen_next_evt);
        drv = new(gen2drv_mbox, uart_interface_virtual);
        mon = new(mon2scb_mbox_in, mon2scb_mbox_out, uart_interface_virtual);
        scb = new(mon2scb_mbox_in, mon2scb_mbox_out, gen_next_evt);
    endfunction

    task run(int run_count);
        drv.reset();
        fork
            gen.run(run_count);
            drv.run();
            mon.run();
            scb.run();
        join_any
        #10;
        scb.report();
    endtask
endclass

module tb_uart_sv ();
    parameter BAUD_TIME = (100_100_100 / 9600) * 10;
    logic clk = 0;

    environment env;

    uart_interface uart_if (clk);

    uart_sv dut (
        .clk     (clk),
        .rst     (uart_if.rst),
        .tx_start(uart_if.tx_start),
        .tx_data (uart_if.tx_data),
        .tx_busy (uart_if.tx_busy),
        .tx      (uart_if.tx)
    );

    always #5 clk = ~clk;

    initial begin
        env = new(uart_if);
        env.run(200);
        $finish;
    end
endmodule