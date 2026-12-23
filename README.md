# Digital Watch & Stopwatch

> Watch와 Stopwatch 기능을 통합한 디지털 시계

2026-10-19 · 팀 · Watch 설계 및 통합 담당  
RTL · FPGA · FSM · Counter

<sub>• RTL — Register Transfer Level(레지스터 전송 수준)</sub>  
<sub>• FPGA — Field-Programmable Gate Array(사용자가 회로를 구성하는 반도체)</sub>  
<sub>• FSM — Finite State Machine(유한 상태 머신)</sub>  
<sub>• Counter — 카운터(입력에 따라 값을 세는 회로)</sub>

## 프로젝트 종합 분석

<!-- project-review-data-v2: [["기술 개념 이해",87,"FSM·Counter·Debouncer·FND 데이터 흐름"],["실습 기술 활용",92,"Watch 시간 설정·증감 제어 및 모듈 연계"],["동작 확인·분석",83,"설정 전후 파형·보드 시연, 장시간·동시 입력 미확인"],["학습 정리·보완",77,"RTL·TB·XDC 확보, Reset 표기 차이 및 재현 절차 보완"]] -->

![프로젝트 종합 평가 시각화](assets/project-review.svg)

<sub>교육용 산출물 기반 AI 정성 평가 · 4개 영역 동일 비중 평균</sub>

<sub>점수는 근거 충실도 추정치이며 실제 성능·개인 숙련도 측정값 아님. 시뮬레이션 재실행 없음.</sub>

**학습 성과**

- Button Debouncer: 기계식 버튼 바운스 제거 및 입력 안정화
- Control Unit: FSM을 이용한 상·하위 자리 선택 및 설정 모드 제어
- Datapath: Counter의 시간 증가·설정값 증감과 표시 데이터 생성
- FND Controller: 자리 선택 및 주기적 출력으로 7-segment 표시
- Testbench: 초기화 → 시간 설정 → 기본 시계 복귀 파형 분석

**보완할 점**

- Reset 일관성: Watch 발표자료의 UPPER와 RTL의 LOWER 초기 상태 차이 확인
- 입력 경계 조건: 시간 자리 올림·내림, 동시 버튼 입력, 설정 모드 전환 확인
- 클럭 설계: 100 MHz 기반 tick 오차와 7-segment 주사 주기 분석
- FPGA 타이밍: Synthesis/Implementation 후 setup·hold slack 및 장시간 시간 오차 확인

## 목차

[담당 영역](#담당-영역) · [Architecture](#architecture) · [기능별 FSM](#기능별-fsm) · [동작 확인](#동작-확인) · [데모 영상](#데모-영상) · [소스 및 실행](#소스-및-실행)

## 담당 영역

- Watch 기능 담당. 시계 동작 및 시간 설정 파형 분석.

## Architecture

### Block Diagram

🟩 Watch

![Block Diagram](assets/slide-block-1.png)

#### Watch

![Watch](assets/slide-block-2.png)

- **Button Debouncer**: 8-bit Shift Register와 Edge Detection을 통한 채터링 제거 및 1클럭 펄스 생성
- **Control Unit**: FSM 기반 설정 자리 선택 및 시간 증감 제어 신호 생성
- **Datapath**: 10ms Tick과 Counter를 통한 시간 계수 및 설정 모드의 시간 값 증감
- **FND Controller**: 시간 값의 7-Segment 표시 및 설정 자리의 깜빡임 제어

#### Stopwatch

![Stopwatch](assets/slide-block-3.png)

## 기능별 FSM

### 🟩 Watch

![Watch FSM](assets/fsm-watch.svg)

sw_set_mode=1: btnL·btnR로 자리 선택, btnU·btnD로 선택한 자리 증감 · 화살표의 / 뒤: sel_reg 출력값 · Reset: 발표자료는 UPPER, control_unit_watch.v는 LOWER로 초기화

| State Transition | Expression | Function |
| --- | --- | --- |
| UPPER → LOWER | btnR=1 | 하위 2자리 선택 (sel_pos=0) |
| LOWER → UPPER | btnR=0 && btnL=1 | 상위 2자리 선택 (sel_pos=1) |
| LOWER → LOWER | btnR=1 | 하위 2자리 유지 |
| UPPER → UPPER | btnR=0 && btnL=1 | 상위 2자리 유지 |

<sub>공통 조건: sw_set_mode=1 · btnR 우선 · rst=1 → LOWER (RTL 기준)</sub>

### Stopwatch

![Stopwatch FSM](assets/fsm-stopwatch.svg)

정지 상태: 초기화 및 표시 모드 변경 처리 후 STOP 상태로 복귀

| State Transition | Expression | Function |
| --- | --- | --- |
| STOP → RUN | btnR=1 | Stopwatch 동작 (run_stop=1) |
| RUN → STOP | btnR=1 | Stopwatch 정지 (run_stop=0) |
| STOP → CLEAR | btnR=0 && btnL=1 | 카운터 초기화 (clear=1) |
| CLEAR → STOP | 다음 clk 상승 에지 | 초기화 종료 (clear=0) |
| STOP → MODE | btnR=0 && btnL=0 && btnU=1 | 표시 모드 반전 |
| MODE → STOP | 다음 clk 상승 에지 | 변경 모드 유지 및 정지 |

<sub>btnR=btn_run_stop, btnL=btn_clear, btnU=btn_mode · rst=1 → STOP</sub>

### Timer

![Timer FSM](assets/fsm-timer.svg)

timer_mode=1, sw_set_mode=0: 카운트 진행 · 타이머 모드 해제 시 STOP 복귀 및 clear 활성화

| State Transition | Expression | Function |
| --- | --- | --- |
| STOP → RUN | sw_set_mode=0 && btnR=1 && timer_zero=0 | 타이머 카운트 시작 |
| RUN → STOP | btnR=1 OR sw_set_mode=1 OR timer_zero=1 | 카운트 정지 |
| STOP → CLEAR | sw_set_mode=0 && btnL=1 && !(btnR && !timer_zero) | 타이머 초기화 (clear=1) |
| CLEAR → STOP | 다음 clk 상승 에지 | 초기화 종료 |
| ANY → STOP | timer_mode=0 | 타이머 모드 해제 및 clear=1 |

<sub>ST_ 접두어 생략 · 일반 전이: timer_mode=1 · btnR=btn_run_stop, btnL=btn_left · rst=1 → STOP</sub>

### Timer 설정

![Timer 설정 FSM](assets/fsm-timer-set.svg)

sw_set_mode=1: 좌우 버튼으로 자리 선택, 상하 버튼으로 값 변경 · 펄스 유지: 1클럭

| State Transition | Expression | Function |
| --- | --- | --- |
| STOP → LEFT | btnL=1 | 상위 2자리 선택 |
| LEFT → STOP | 다음 clk 상승 에지 | sel_front=1 반영 |
| STOP → RIGHT | btnL=0 && btnR=1 | 하위 2자리 선택 |
| RIGHT → STOP | 다음 clk 상승 에지 | sel_front=0 반영 |
| STOP → UP | btnL=0 && btnR=0 && btnU=1 | 선택 자리 증가 (up_pulse=1) |
| UP → STOP | 다음 clk 상승 에지 | 증가 펄스 종료 |
| STOP → DOWN | btnL=0 && btnR=0 && btnU=0 && btnD=1 | 선택 자리 감소 (down_pulse=1) |
| DOWN → STOP | 다음 clk 상승 에지 | 감소 펄스 종료 |

<sub>ST_ 접두어 생략 · STOP에서 진입: timer_mode=1 && sw_set_mode=1 · btnR=btn_run_stop</sub>

## 동작 확인

![초기화 → 50ms 동안 시계 동작 → 시간 설정 모드 진입](assets/001_watch-set-mode-entry-waveform.png)

*초기화 → 50ms 동안 시계 동작 → 시간 설정 모드 진입*



![btnD → btnD → btnL → btnU 입력을 통한 시간 값 변경](assets/002_watch-time-setting-waveform.png)

*btnD → btnD → btnL → btnU 입력을 통한 시간 값 변경*



![시간 설정 종료 및 sec_msec 표시 전환 후 기본 시계 동작 확인](assets/003_watch-set-mode-exit-waveform.png)

*시간 설정 종료 및 sec_msec 표시 전환 후 기본 시계 동작 확인*



## 데모 영상

[동작 영상](assets/004_fnd-flicker-troubleshooting.mp4)

*Trouble Shooting - 카메라로 촬영 시 깜빡거림 현상을 분주기 클럭률을 800Hz → 3200Hz로 변경하여 해결.*



[동작 영상](assets/005_watch-time-setting-demo.mp4)

*Watch 시간 설정*



[동작 영상](assets/006_stopwatch-operation-demo.mp4)

*Stopwatch 동작 확인*



## 소스 및 실행

[constraints/](constraints/) · [rtl/](rtl/) · [tb/](tb/) · [파일 구조](FILE_MAP.md) · [필요 파일](FILES_REQUIRED.md) · [발표 자료](docs/presentation.pptx)
