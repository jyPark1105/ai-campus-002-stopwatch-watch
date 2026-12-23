`timescale 1ns / 1ps

module tb_stopwatch_watch ();

    reg clk, rst, btnR, btnL, btnU, btnD;
    reg sw_stopwatch;       // sw[0]
    reg sw_display_mode;    // sw[1]
    reg sw_set_mode;        // sw[2]
    reg sw_timer;           // sw[15]
    wire [3:0] fnd_com;
    wire [7:0] fnd_font;

    // btn_debounce.v : F_COUNT = 100_000 → 1ms마다 샘플링, 8샘플 연속 1이어야 인식 (8ms)
    // BT_PUSH_TIME = 1,000,000클럭 = 10ms (8ms 이상이므로 정상 인식)
    parameter BT_PUSH_TIME = 100_000 * 10;

    // #1: 1ns
    // 1msec = 1,000,000ns
    parameter MSEC = 100_000 * 10;  // 1msec

    stopwatch_watch DUT (
        .clk(clk),
        .rst(rst),
        .btnR(btnR),
        .btnL(btnL),
        .btnU(btnU),
        .btnD(btnD),
        .sw_stopwatch(sw_stopwatch),
        .sw_display_mode(sw_display_mode),
        .sw_set_mode(sw_set_mode),
        .sw_timer(sw_timer),
        .fnd_com(fnd_com),
        .fnd_font(fnd_font)
    );

    always #5 clk = ~clk;

    initial begin
        // 초기화: clk=0, rst=1, 버튼-스위치 모두 0, 10ns 뒤 rst=0 → 리셋 해제
        clk  = 0;
        rst  = 1;
        btnR = 0;
        btnL = 0;
        btnU = 0;
        btnD = 0;
        sw_stopwatch = 0;       // sw[0] == 1'b1 → stopwatch 선택, 0 → watch
        sw_display_mode = 0;    // sw[1] == 1'b0 → hour/min
        sw_set_mode = 0;        // sw[2] == 1'b1 → 설정 모드
        sw_timer = 0;           // sw[15] → stopwatch, timer mode
        #(MSEC); // 0ms ~ 1ms (1ms 지연)
        rst  = 0;

        // --------------------------------------------------------------------------------------------------
        /* [템플릿] 1) 버튼 push (1) & pop (0) 과정
        btnR = 1;   // 필요 버튼으로 수정!
        repeat (BT_PUSH_TIME) @(posedge clk);   // 1_000_000클럭동안 누름 (10ms)
        btnR = 0;
        */

        /* [템플릿] 2) 스위치 ON (1) & OFF (0) 과정
        sw_timer = 1'b1; // 필요 스위치로 수정!
        repeat (10) begin
            #(MSEC * 10);   // 100ms 대기 (10ms * 10)
        end

        // 1ms 대기
        #(MSEC);

        // to change of fnd display mode : sec_msec → hour_min
        sw_display_mode = 1'b0;

        // 10ms 대기
        #(10 * MSEC);
        */
        // --------------------------------------------------------------------------------------------------

        // ==========================================
        // [1] 스톱워치 기능 테스트 (sw[0] = 1) -> stopwatch 킴, sec_msec 로 보여줌, 시작, 멈춤, mode 눌러서 1씩 감소, 시작, 멈춤, mode 눌러서 1씩 증가, 시작, 멈춤, 클리어, stopwatch 끔, stopwatch 킴
        // ==========================================
        sw_stopwatch = 1'b1;    // stopwatch on
        repeat (10) begin   // 1ms ~ 101ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (1ms ~ 101ms 구간을 10번 반복)
        end
        #(MSEC); // 101ms ~ 102ms (1ms 지연)

        sw_display_mode = 1'b1;    // stopwatch_sec_msec 으로 보여줌
        repeat (10) begin   // 102ms ~ 202ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (102ms ~ 202ms 구간을 10번 반복)
        end
        #(MSEC); // 202ms ~ 203ms (1ms 지연)

        // 211ms ~ 230ms까지 run_stop (R)값 1
        // c_state랑 n_state랑 0 -> 1로 변화
        btnR = 1;   // run_stop == 1 -> run
        repeat (BT_PUSH_TIME) @(posedge clk); // 203ms ~ 213ms (버튼 누르는 시간 10ms)
        btnR = 0;
        #(10 * MSEC); // 213ms ~ 223ms (10ms 지연)

        btnR = 1;   // run_stop == 1 -> stop
        repeat (BT_PUSH_TIME) @(posedge clk); // 223ms ~ 233ms (버튼 누르는 시간 10ms)
        btnR = 0;
        #(10 * MSEC); // 233ms ~ 243ms (10ms 지연)

        btnU = 1;   // mode == 1 -> mode (1씩 감소)
        repeat (BT_PUSH_TIME) @(posedge clk); // 243ms ~ 253ms (버튼 누르는 시간 10ms)
        btnU = 0;
        #(10 * MSEC); // 253ms ~ 263ms (10ms 지연)

        btnR = 1;   // run_stop == 1 -> run
        repeat (BT_PUSH_TIME) @(posedge clk); // 263ms ~ 273ms (버튼 누르는 시간 10ms)
        btnR = 0;
        #(10 * MSEC); // 273ms ~ 283ms (10ms 지연)

        btnR = 1;   // run_stop == 1 -> stop
        repeat (BT_PUSH_TIME) @(posedge clk); // 283ms ~ 293ms (버튼 누르는 시간 10ms)
        btnR = 0;
        #(10 * MSEC); // 293ms ~ 303ms (10ms 지연)

        btnU = 1;   // mode == 1 -> mode (1씩 증가)
        repeat (BT_PUSH_TIME) @(posedge clk); // 303ms ~ 313ms (버튼 누르는 시간 10ms)
        btnU = 0;
        #(10 * MSEC); // 313ms ~ 323ms (10ms 지연)

        btnR = 1;   // run_stop == 1 -> run
        repeat (BT_PUSH_TIME) @(posedge clk); // 323ms ~ 333ms (버튼 누르는 시간 10ms)
        btnR = 0;
        #(10 * MSEC); // 333ms ~ 343ms (10ms 지연)

        btnR = 1;   // run_stop == 1 -> stop
        repeat (BT_PUSH_TIME) @(posedge clk); // 343ms ~ 353ms (버튼 누르는 시간 10ms)
        btnR = 0;
        #(10 * MSEC); // 353ms ~ 363ms (10ms 지연)

        btnL = 1;   // clear == 1 --> clear
        repeat (BT_PUSH_TIME) @(posedge clk); // 363ms ~ 373ms (버튼 누르는 시간 10ms)
        btnL = 0;
        #(10 * MSEC); // 373ms ~ 383ms (10ms 지연)

        sw_stopwatch = 1'b0;    // stopwatch off
        repeat (10) begin   // 383ms ~ 483ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (383ms ~ 483ms 구간을 10번 반복)
        end
        #(MSEC); // 483ms ~ 484ms (1ms 지연)

        sw_stopwatch = 1'b1;    // stopwatch on
        repeat (10) begin   // 484ms ~ 584ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (484ms ~ 584ms 구간을 10번 반복)
        end
        #(MSEC); // 584ms ~ 585ms (1ms 지연)

        // ==========================================
        // [2] stopwatch_timer 테스트(sw[15] = 1)
        // ==========================================

        sw_timer = 1'b1;    // stopwatch_timer on
        repeat (10) begin   // 585ms ~ 685ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (585ms ~ 685ms 구간을 10번 반복)
        end
        #(MSEC); // 685ms ~ 686ms (1ms 지연)

        // ==========================================
        // [2-1] 타이머 세팅 기능 테스트 (sw[2] = 1)
        // ==========================================
        sw_set_mode = 1'b1;    // stopwatch_set_mode on
        repeat (10) begin   // 686ms ~ 786ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (686ms ~ 786ms 구간을 10번 반복)
        end
        #(MSEC); // 786ms ~ 787ms (1ms 지연)

        // a. sw[1] == 1, sec_msec 상태에서 동작 확인

        btnR = 1;   // right 점멸 (뒷 두자리 선택)
        repeat (BT_PUSH_TIME) @(posedge clk); // 787ms ~ 797ms (버튼 누르는 시간 10ms)
        btnR = 0;
        #(10 * MSEC); // 797ms ~ 807ms (10ms 지연)

        btnD = 1;   // 0->99 (down)
        repeat (BT_PUSH_TIME) @(posedge clk); // 807ms ~ 817ms (버튼 누르는 시간 10ms)
        btnD = 0;
        #(10 * MSEC); // 817ms ~ 827ms (10ms 지연)

        btnU = 1;   // 99 -> 1 (up)
        repeat (2 * BT_PUSH_TIME) @(posedge clk); // 827ms ~ 847ms (버튼 누르는 시간 20ms)
        btnU = 0;
        #(10 * MSEC); // 847ms ~ 857ms (10ms 지연)

        btnL = 1;   // left 점멸 (앞 두자리 선택)
        repeat (BT_PUSH_TIME) @(posedge clk); // 857ms ~ 867ms (버튼 누르는 시간 10ms)
        btnL = 0;
        #(10 * MSEC); // 867ms ~ 877ms (10ms 지연)

        btnD = 1;   // 0->59 (down)
        repeat (BT_PUSH_TIME) @(posedge clk); // 877ms ~ 887ms (버튼 누르는 시간 10ms)
        btnD = 0;
        #(10 * MSEC); // 887ms ~ 897ms (10ms 지연)

        btnU = 1;   // 59->1 (up)
        repeat (2 * BT_PUSH_TIME) @(posedge clk); // 897ms ~ 917ms (버튼 누르는 시간 20ms)
        btnU = 0;
        #(10 * MSEC); // 917ms ~ 927ms (10ms 지연)

        sw_set_mode = 1'b0;    // stopwatch_set_mode off
        repeat (10) begin   // 927ms ~ 1027ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (927ms ~ 1027ms 구간을 10번 반복)
        end
        #(MSEC); // 1027ms ~ 1028ms (1ms 지연)

        btnR = 1;   // run_stop == 1 -> run 하고 stop 되는지 확인 (1sec 1msec -> 0 동작 확인)
        repeat (BT_PUSH_TIME) @(posedge clk); // 1028ms ~ 1038ms (버튼 누르는 시간 10ms)
        btnR = 0;
        #(10 * MSEC); // 1038ms ~ 1048ms (10ms 지연)


        // b. sw[1] == 0, sec_msec 상태에서 동작 확인

        sw_set_mode = 1'b1;    // stopwatch_set_mode on
        repeat (10) begin   // 1048ms ~ 1148ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (1048ms ~ 1148ms 구간을 10번 반복)
        end
        #(MSEC); // 1148ms ~ 1149ms (1ms 지연)

        sw_display_mode = 1'b0;    // stopwatch_hour_min 으로 보여줌
        repeat (10) begin   // 1149ms ~ 1249ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (1149ms ~ 1249ms 구간을 10번 반복)
        end
        #(MSEC); // 1249ms ~ 1250ms (1ms 지연)

        btnR = 1;   // right 점멸 (뒷 두자리 선택_min)
        repeat (BT_PUSH_TIME) @(posedge clk); // 1250ms ~ 1260ms (버튼 누르는 시간 10ms)
        btnR = 0;
        #(10 * MSEC); // 1260ms ~ 1270ms (10ms 지연)

        btnD = 1;   // 0->59 (down)
        repeat (BT_PUSH_TIME) @(posedge clk); // 1270ms ~ 1280ms (버튼 누르는 시간 10ms)
        btnD = 0;
        #(10 * MSEC); // 1280ms ~ 1290ms (10ms 지연)

        btnU = 1;   // 59 -> 1 (up)
        repeat (2 * BT_PUSH_TIME) @(posedge clk); // 1290ms ~ 1310ms (버튼 누르는 시간 20ms)
        btnU = 0;
        #(10 * MSEC); // 1310ms ~ 1320ms (10ms 지연)

        btnL = 1;   // left 점멸 (앞 두자리 선택_hour)
        repeat (BT_PUSH_TIME) @(posedge clk); // 1320ms ~ 1330ms (버튼 누르는 시간 10ms)
        btnL = 0;
        #(10 * MSEC); // 1330ms ~ 1340ms (10ms 지연)

        btnD = 1;   // 0->23 (down)
        repeat (BT_PUSH_TIME) @(posedge clk); // 1340ms ~ 1350ms (버튼 누르는 시간 10ms)
        btnD = 0;
        #(10 * MSEC); // 1350ms ~ 1360ms (10ms 지연)

        btnU = 1;   // 23->1 (up)
        repeat (2 * BT_PUSH_TIME) @(posedge clk); // 1360ms ~ 1380ms (버튼 누르는 시간 20ms)
        btnU = 0;
        #(10 * MSEC); // 1380ms ~ 1390ms (10ms 지연)

        sw_set_mode = 1'b0;    // stopwatch_set_mode off
        repeat (10) begin   // 1390ms ~ 1490ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (1390ms ~ 1490ms 구간을 10번 반복)
        end
        #(MSEC); // 1490ms ~ 1491ms (1ms 지연)

        btnR = 1;   // run_stop == 1 -> run (1hour 1min에서 줄어드는지 동작 확인)
        repeat (BT_PUSH_TIME) @(posedge clk); // 1491ms ~ 1501ms (버튼 누르는 시간 10ms)
        btnR = 0;
        #(10 * MSEC); // 1501ms ~ 1511ms (10ms 지연)

        btnR = 1;   // run_stop == 1 -> stop (멈추는지 동작 확인)
        repeat (BT_PUSH_TIME) @(posedge clk); // 1511ms ~ 1521ms (버튼 누르는 시간 10ms)
        btnR = 0;
        #(10 * MSEC); // 1521ms ~ 1531ms (10ms 지연)

        btnL= 1;   // clear
        repeat (BT_PUSH_TIME) @(posedge clk); // 1531ms ~ 1541ms (버튼 누르는 시간 10ms)
        btnL= 0;
        #(10 * MSEC); // 1541ms ~ 1551ms (10ms 지연)

        sw_timer = 1'b0;    // stopwatch_timer off
        repeat (10) begin   // 1551ms ~ 1651ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (1551ms ~ 1651ms 구간을 10번 반복)
        end
        #(MSEC); // 1651ms ~ 1652ms (1ms 지연)

        // ==========================================
        // [3] Watch 테스트 (sw[0] = 0)
        // ==========================================

        // 0) Stopwatch to Watch (sw[0] == 1'b0)
        sw_stopwatch = 1'b0;
        repeat (10) begin   // 1652ms ~ 1752ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (1652ms ~ 1752ms 구간을 10번 반복)
        end
        #(MSEC); // 1752ms ~ 1753ms (1ms 지연)

        // a) Enter set mode (sw[2] == 1'b1)
        sw_set_mode = 1'b1;
        repeat (10) begin   // 1753ms ~ 1853ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (1753ms ~ 1853ms 구간을 10번 반복)
        end
        #(MSEC); // 1853ms ~ 1854ms (1ms 지연)

        // b) Clock initialization (rst = 1 & rst = 0)
        rst = 1;
        #(MSEC); // 1854ms ~ 1855ms (1ms 지연)
        rst = 0;
        #(MSEC); // 1855ms ~ 1856ms (1ms 지연)

        // c) 00 → 58, down count (2 press btnD)
        btnD = 1;
        repeat (BT_PUSH_TIME) @(posedge clk); // 1856ms ~ 1866ms (버튼 누르는 시간 10ms)
        btnD = 0;
        #(10 * MSEC); // 1866ms ~ 1876ms (10ms 지연)

        btnD = 1;
        repeat (BT_PUSH_TIME) @(posedge clk); // 1876ms ~ 1886ms (버튼 누르는 시간 10ms)
        btnD = 0;

        // d) To change MSB 2-bits (1 press btnL)
        btnL = 1;   // 필요 버튼으로 수정!
        repeat (BT_PUSH_TIME) @(posedge clk); // 1886ms ~ 1896ms (버튼 누르는 시간 10ms)
        btnL = 0;
        #(MSEC); // 1896ms ~ 1897ms (1ms 지연)

        // e) 12 → 13, up count (1 press btnU)
        btnU = 1;
        repeat (BT_PUSH_TIME) @(posedge clk); // 1897ms ~ 1907ms (버튼 누르는 시간 10ms)
        btnU = 0;
        #(MSEC); // 1907ms ~ 1908ms (1ms 지연)

        // f) Exit set mode (sw[2] == 1'b0)
        sw_set_mode = 1'b0;
        #(10 * MSEC); // 1908ms ~ 1918ms (10ms 지연)

        // g) Change display mode, hour_min → sec_msec (sw[1] == 1'b1)
        sw_display_mode = 1'b1;
        repeat (10) begin   // 1918ms ~ 2018ms (10ms씩 10번 반복)
            #(MSEC * 10);   // 1회당 10ms (1918ms ~ 2018ms 구간을 10번 반복)
        end
        #(MSEC); // 2018ms ~ 2019ms (1ms 지연)

        // h) run 1 sec & reset
        repeat (100) begin   // 2019ms ~ 3019ms (10ms씩 100번 반복)
            #(MSEC * 10);   // 1회당 10ms (2019ms ~ 3019ms 구간을 100번 반복)
        end
        #(MSEC); // 3019ms ~ 3020ms (1ms 지연)
        rst = 1;
        #(MSEC); // 3020ms ~ 3021ms (1ms 지연)
        rst = 0;

        // i) simulation stop
        #(10*MSEC); // 3021ms ~ 3031ms (10ms 지연)
        $stop;
    end

endmodule