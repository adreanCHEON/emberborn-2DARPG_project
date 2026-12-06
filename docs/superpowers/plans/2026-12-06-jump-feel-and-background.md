# 점프 손맛 조정 + 임시 맵 배경 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 플레이어 점프를 카타나 제로/나인 솔즈 같은 빠른 액션 손맛으로 바꾸고, 이동이 보이도록 패럴랙스 배경과 거리 눈금을 추가한다.

**Architecture:** `scripts/player.gd`에서 높이·시간 기반 파라미터로 중력/초속도를 계산하고, 물리 처리를 `_apply_gravity` / `_update_timers` / `_handle_jump` / `_handle_horizontal`로 나눈다(나중에 2단 점프·공중 대시를 `_handle_jump` 옆에 붙이기 쉽게). 배경은 `scenes/main.tscn`에 Parallax2D 레이어로, 거리 눈금은 `scripts/ground_markers.gd`가 런타임에 생성한다.

**Tech Stack:** Godot 4.7.2 (GDScript), 헤드리스 테스트 = `SceneTree`를 상속한 스크립트를 `godot --headless -s`로 실행.

**Spec:** `docs/superpowers/specs/2026-12-06-jump-feel-and-background-design.md`

## Global Constraints

- Godot 실행 파일: `D:/Tools/Godot/godot.exe` (4.7.2). 물리 틱 60Hz 기본값 유지.
- 입력 액션 이름은 기존 그대로: `move_left`, `move_right`, `move_down`, `jump` (W/Space).
- 수치(스펙 그대로): `jump_height=140`, `time_to_apex=0.30`, `fall_gravity_multiplier=1.5`, `jump_cut=0.4`, `max_fall_speed=1400`, `fast_fall_multiplier=1.8`, `coyote_time=0.1`, `jump_buffer_time=0.1`, `move_speed=320`, `acceleration=6000`, `friction=6000`.
- 모든 튜닝 값은 `@export`.
- 배경: 그림 파일 없이 도형(ColorRect/Polygon2D)만. 먼 산 scroll_scale 0.2, 중간 기둥 0.5, 눈금 200px 간격.
- 코드 주석·커밋 메시지는 한국어.

## Review Focus

1. 점프 키를 계속 누른 채 착지 → 자동으로 다시 점프하면 안 됨 (just_pressed + 버퍼만).
2. 점프 직후 코요테 타임이 남아 있어 공중에서 한 번 더 점프되면 안 됨 (점프 시 코요테 소모).
3. 하강 중에 점프 키를 떼도 jump cut이 적용되면 안 됨 (상승 중에만).
4. S 빠른 낙하 + 긴 낙하에서도 낙하 속도는 `max_fall_speed`를 넘지 않음.
5. 코요테 시간이 지난 뒤(예: 0.15초) 점프 입력은 무시됨.

---

### Task 1: 점프·이동 물리 (scripts/player.gd)

**Files:**
- Modify: `scripts/player.gd` (전체 재작성)
- Create: `tests/test_player_movement.gd`

**Interfaces:**
- Produces: `player.gd`의 계산 프로퍼티 `rise_gravity: float` (=2h/t²), `fall_gravity: float` (=rise_gravity×fall_gravity_multiplier), `jump_velocity: float` (=−2h/t, 음수). 내부 함수 `_apply_gravity(delta)`, `_update_timers(delta)`, `_handle_jump()`, `_handle_horizontal(delta)` — `_physics_process`는 이 순서로 호출 후 `move_and_slide()`.

- [ ] **Step 1: 실패하는 테스트 작성** — `tests/test_player_movement.gd` (`extends SceneTree`)
  - 테스트 월드: 큰 바닥(StaticBody2D, 상면 y=0, x −2000..0)과 그 오른쪽은 허공(낭떠러지). 플레이어는 `res://scenes/player.tscn` 인스턴스, (−1000, 0)에서 착지 대기.
  - 헬퍼: `step(n)` = `await physics_frame` n회. 각 테스트 전에 입력 해제·플레이어 위치/속도 리셋 후 착지까지 대기.
  - `test_computed_values`: `rise_gravity≈3111.1`, `jump_velocity≈-933.3`, `fall_gravity≈4666.7` (오차 1).
  - `test_full_jump`: jump 누른 채 유지 → 최고점 높이 140±8px, 재착지까지 0.55±0.05초.
  - `test_jump_cut`: jump 누르고 3프레임 뒤 뗌 → 최고점 < 70px.
  - `test_no_cut_while_falling`: 최고점 이후 jump 뗌 → 그 프레임 전후 velocity.y 감소 없음(×0.4 안 됨).
  - `test_hold_no_rejump`: jump 계속 누름 → 착지 후 20프레임 동안 is_on_floor 유지.
  - `test_coyote`: 바닥 끝(x=−10)에서 오른쪽으로 걸어 떨어진 뒤 0.05초 시점 jump → velocity.y < 0.
  - `test_coyote_expired`: 떨어진 뒤 0.15초 시점 jump → velocity.y ≥ 0.
  - `test_no_double_via_coyote`: 땅에서 점프 후 2프레임 뒤 다시 just_pressed → velocity.y가 다시 jump_velocity로 리셋되지 않음.
  - `test_jump_buffer`: 하강 중 착지 0.05초 전 jump 누름 → 착지 후 2프레임 안에 velocity.y < 0.
  - `test_max_fall`: 낭떠러지 아래로 S 누른 채 2초 낙하 → velocity.y ≤ 1400.
  - `test_horizontal_snap`: move_right 누름 → 4프레임(≈0.067초) 안에 velocity.x == 320.
  - 모든 결과를 `PASS name`/`FAIL name: 상세`로 출력, 실패가 있으면 `quit(1)` 아니면 `quit(0)`.

- [ ] **Step 2: 실패 확인**
  Run: `D:/Tools/Godot/godot.exe --headless --path . -s tests/test_player_movement.gd`
  Expected: `rise_gravity` 미정의 등으로 FAIL, exit code 1.

- [ ] **Step 3: `scripts/player.gd` 구현** — Global Constraints의 수치를 `@export`로. 타이머 2개(`_coyote_timer`, `_jump_buffer_timer`). 하강 판정 `velocity.y > 0`일 때 `fall_gravity`(+S면 ×`fast_fall_multiplier`), 그 외 `rise_gravity`; 이후 `min(velocity.y, max_fall_speed)`. 점프 성공 시 두 타이머 0으로. jump cut은 `is_action_just_released("jump") and velocity.y < 0`일 때만.

- [ ] **Step 4: 통과 확인** — 같은 명령, Expected: 모든 줄 PASS, exit code 0.

- [ ] **Step 5: 커밋** — `git add scripts/player.gd tests/test_player_movement.gd` → `점프 손맛 조정: 높이·시간 기반 중력, 가변 점프, 코요테·버퍼`

### Task 2: 패럴랙스 배경 + 거리 눈금

**Files:**
- Modify: `scenes/main.tscn`
- Create: `scripts/ground_markers.gd`, `tests/test_background.gd`

**Interfaces:**
- Consumes: 없음 (Task 1과 독립).
- Produces: `main.tscn` 노드 `Sky`(CanvasLayer layer=-10 + 전체화면 ColorRect), `FarMountains`(Parallax2D, scroll_scale (0.2,1)), `MidPillars`(Parallax2D, scroll_scale (0.5,1)), `GroundMarkers`(Node2D, script `ground_markers.gd`). `ground_markers.gd`: `@export var spacing := 200.0`, `@export var from_x := -3000.0`, `@export var to_x := 3000.0`, `@export var ground_y := 600.0`; `_ready()`에서 각 x마다 세로 눈금(ColorRect) + 거리 Label(`"%d" % x`) 생성.

- [ ] **Step 1: 실패하는 테스트 작성** — `tests/test_background.gd`: main.tscn 인스턴스 후 1프레임 대기.
  - `test_layers`: `FarMountains.scroll_scale.x == 0.2`, `MidPillars.scroll_scale.x == 0.5`, 둘 다 자식 1개 이상, `Sky`가 CanvasLayer이고 layer < 0.
  - `test_markers`: `GroundMarkers`의 Label 개수 == 31 (−3000..3000, 200 간격), 그중 하나의 text == `"0"`.
- [ ] **Step 2: 실패 확인** — `D:/Tools/Godot/godot.exe --headless --path . -s tests/test_background.gd` → FAIL, exit 1.
- [ ] **Step 3: 구현** — 산은 Polygon2D 삼각형 실루엣 몇 개, Parallax2D `repeat_size`로 가로 반복; 기둥은 ColorRect를 일정 간격으로. 색은 하늘보다 진하고 땅보다 밝게(빌더 재량). 땅 위 타이틀 문구는 유지.
- [ ] **Step 4: 통과 확인** — 같은 명령, 전부 PASS, exit 0. Task 1 테스트도 다시 돌려 PASS 확인.
- [ ] **Step 5: 커밋** — `패럴랙스 임시 배경과 200px 거리 눈금 추가`

### Task 3: 실제 실행 확인

- [ ] **Step 1:** `D:/Tools/Godot/godot.exe --path .` 로 창 실행, 로그에 에러 없음 확인, 사용자에게 플레이 테스트 요청.
- [ ] **Step 2:** 필요 시 수치 조정 후 테스트 재실행 + 커밋.
