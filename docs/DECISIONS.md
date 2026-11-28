# 결정 기록

새 결정은 위에 추가한다. 형식: 날짜 · 무엇을 · 왜 · 어디에 반영했는지(검사/코드/글).
무엇을 만드는지는 `docs/CONCEPT.md`, 만드는 순서는 `docs/ROADMAP.md`에 있다. 콘셉트를 정한 과정은 그 문서들과 방향 논의 대화에 있다.

## 2026-11-29 · 0단계: era-game의 뼈대를 가져오고 옛 게임의 규칙은 뺀다

- 문제: era2-game은 그림과 문서만 있고 실행되는 게임이 없었다. era-game(`../era-game`)에 결정론 시뮬레이션, `./verify`, 검사 규칙, 리플레이·골든, 봇, 터치 스틱, 훅이 이미 있고 검증되어 있다.
- 결정(가져온 것): 아래는 구조만 옮기고 era-game의 게임 규칙(횃불, 연료, 장작, 밤, 강화 카드, 적, 캐릭터 셋, 점수)은 하나도 가져오지 않았다.
  - `src/sim/`: `World`(고정 스텝, `later`, `events`, 시드 rng), `InputFrame`(held/pressed와 끊어진 방향 번호 `stick`), `rng.gd`(그대로), `config.gd`(STEP, VIEW, FIELD, STICK_DIRECTIONS 64, PLAYER), `player.gd`(걷기만).
  - 행동 이름은 CONCEPT의 조작 표대로 `left/right/up/down/attack/skill/dodge/pause`(`Config.ACTIONS`). 키: WASD·방향키, J 공격, K 기술, Space 회피, Esc 일시정지. 패드: 왼쪽 스틱과 십자키, X 공격, Y 기술, A 회피, Start 일시정지. era-game의 `dash`, `pick_N`, `restart`, `reroll`, `retry`는 뺐다. attack·skill·dodge는 `InputFrame`으로 월드까지 가고 아직 아무 일도 하지 않는다(`walk_test`의 `_idle_actions`가 지킨다). 일시정지는 era-game처럼 월드 밖의 일이다: `main.gd`가 멈춘 동안 스텝을 부르지 않는다. 메뉴 화면이 없으므로 화면을 조금 어둡게 할 뿐이다.
  - 패드의 왼쪽 스틱은 터치 스틱과 같은 방향 번호가 된다(`Main.pad_steer`가 `Touch.direction`의 흔들림 막기를 데드존만 바꿔 쓴다). 그래서 패드로 한 판도 리플레이가 정확하다.
  - `./verify`(셸 스크립트 그대로, `--balance`·`--variety`만 뺌), `tools/verify.gd`(`ScriptErrors`로 G5), `tools/checks.gd`.
  - `src/touch.gd`: 스틱(데드존, 방향 유지, 따라오는 고리)과 버튼. 버튼 자리는 CONCEPT대로 오른쪽 아래 큰 공격 버튼, 그 위 기술, 왼쪽 회피, 위쪽 일시정지. era-game의 `?`·음악 버튼, 끝 상자, 안내 화면 데모, 세로 화면 안내는 뺐다(그 화면들이 아직 없다). 버튼 그림은 아직 없어서 원으로 그린다(나중 이름: `touch_ring`, `touch_knob`, `touch_button`. `sprites.gd`는 그림 세션의 것이라 코드 세션이 고치지 않는다).
  - `src/bot.gd`: 들판의 여덟 점을 차례로 스틱으로 걸어가고 점마다 잠깐 선다. 월드를 바꾸지 않고, 기억(다음 점, 선 시간)은 봇 자신의 것이다. 전투 AI는 1단계.
  - `.claude/settings.json`: 편집 뒤 `./verify --check --hook`, 끝날 때 `./verify --hook`, 골든 편집 금지, pstack.
- 결정(검사 규칙): era-game의 D1, D2, D3, S1, C1, C5, B1을 그대로 가져왔다. 모두 이 게임에도 맞는다(시뮬레이션의 순수함, 글자는 UI, 꼼수 주석 금지, 모든 스크립트 컴파일). 더한 것: V1과 D5를 글에서 검사로(`Checks.project`: `project.godot`의 뷰포트가 `Config.VIEW`, 물리 틱이 `1/Config.STEP`. era-game은 이 둘을 주석과 설정으로만 지켰다. 960×540으로 바꾸는 이번 단계에서 어긋나기 쉬워서 자체 bad/good과 함께 넣었다). A2는 뜻을 바꿨다: era-game의 "규칙 데이터가 찾는 그림"(적·강화 아이콘, `Looks`) 대신 "화면이 찾는 그림"(`Painter.problems()`: 검객 18프레임이 `Sprites.frames()`에 있다). 그림 세션이 이름을 바꾸면 여기서 잡힌다.
- 결정(뺀 검사와 이유):
  - A3(픽셀 폰트에 없는 글자): 화면에 쓰는 글자가 아직 없다. 폰트도 새 해상도에 맞게 다시 고른다(CONCEPT). HUD가 생기는 단계에서 폰트와 함께 되살린다.
  - R1(규칙 장면 테스트, `rules_test.gd`): 규칙이 걷기뿐이다. 걷기의 장면은 `tools/walk_test.gd`가 대신한다. 1단계부터 규칙마다 장면을 더한다.
  - E1의 리플레이 대조(사건 수를 점수와 맞춤): 점수도 사건도 아직 없다. `world.events`는 두고, 1단계에서 대조를 되살린다.
  - records·goals 테스트, `--balance`, `--variety`: 저장(Profile)과 목표·음악·전투가 없다. `--variety`는 2단계, `--progress`는 4단계(ROADMAP).
  - `Sprites.selftest()`: era2의 `sprites.gd`에 없다(그 파일은 그림 세션의 것이라 더하지 않았다). A1은 `Sprites.problems()`로 그대로 지킨다.
- 결정(화면): 960×540, PC 창 1920×1080. 배율은 `src/screen.gd`의 규칙: 2배 이상 들어가면 정수, 그보다 작으면 소수, `--sharp`이면 1배 이상에서 정수(CONCEPT의 "선명하게". 설정 화면과 저장이 없으므로 지금은 실행 인자다). 16:9 고정(`aspect="keep"`), 남는 곳은 어두운 띠(`Screen.BAND`). era-game은 웹·모바일에서만 배율을 바꿨지만 이번에는 CONCEPT대로 모든 창에 같은 규칙을 쓴다. 바닥은 단색에 고정 해시로 놓은 풀과 돌(장소 그림은 3단계).
- 결정(그림): 검객은 `md_swordsman_{down,up,side}_{idle0,idle1,walk0..3}`(40×44). 옆모습은 오른쪽을 보고, 왼쪽은 `painter.gd`가 뒤집은 텍스처를 따로 만든다. 걷기 프레임은 걸은 거리(`Player.walked`, 24픽셀마다 한 프레임)로, 서 있기는 스텝 수(30스텝마다)로 넘긴다. 몸은 8방향이다(CONCEPT "방향과 모션", 방향 논의에서 정함): 바라보는 방향을 가장 가까운 여덟 쪽 중 하나로 읽고(`Painter.way`), 그리는 방향 다섯 중 하나를 보인다(`Painter.WAYS`, 옆과 대각은 오른쪽을 보고 왼쪽은 뒤집음). 대각 그림은 아직 없어서 그동안 대각으로 걸으면 앞이나 뒤를 보인다. 대각 그림의 이름(`md_swordsman_downdiag_*`, `md_swordsman_updiag_*`)은 그림 세션이 `docs/shots/art-1.md`에 적기 전까지 임시이고, `Painter.DIAGONALS` 한 곳만 바꾸면 된다. 대각 프레임은 A2 검사(꼭 있어야 하는 그림)에 넣지 않았다. 그려지면 저절로 쓰인다. 그림을 그리는 코드는 새 파일 `src/art/painter.gd`에 있다.
- 결정(숫자): 걷는 속도 160 px/초. era-game의 80을 해상도에 맞춰 두 배로 한 것이라 화면을 가로지르는 시간이 같다. 검객이 화면에서 차지하는 몫은 era-game보다 작아서 느낌은 다를 수 있다. 1단계에서 전투와 함께 맞춘다(CONCEPT "아직 열린 것").
- 골든: 처음 녹화했다. 대본은 `tests/replay_script.gd`(시드 7, 805스텝): 네 방향, 서기, 대각선 둘, 맞선 키, 스틱 세 방향, 왼쪽 위 모서리까지, 길에 누른 attack·skill·dodge. 끝에 (24, 48), 걸은 거리 1753.4 px.
- 심어 본 것(심고 `./verify --check`, 본 뒤 되돌림): `world.gd`의 `randf()` → `[D1]`로 실패. 컴파일되지 않는 `tools/crop.gd` → `[B1]`로 실패. `painter.gd`를 깨면 `verify.gd`가 그것을 불러오다 멈춰 `verify: PASS`가 없으므로 실패. `walk_test.gd`에 null 접근 → G5(`script: 1 runtime error(s)`)로 실패.
- 증명하지 못한 것: 진짜 패드와 휴대폰 터치로 해 보지 않았다(패드 버튼과 스틱 매핑, 터치는 사건을 만들어 넣는 테스트로만 확인). 1366×768 같은 작은 창에서 소수 배율을 눈으로 보지 않았다(규칙은 `touch_test`의 `_scaling`이 확인). 1920×1080 창에서 `--bot`으로 녹화한 프레임은 봤다(`docs/shots/stage0.png`).
- CONCEPT의 "아직 열린 것"에 적었던 질문 셋(걷는 속도, 대각 모습, 패드 버튼)은 방향 논의에서 답해서 main의 CONCEPT에 들어갔다(속도는 1단계에서 정함, 몸은 8방향, 패드는 자리대로).
- 반영: `src/sim/`, `src/main.gd`, `src/main.tscn`, `src/screen.gd`, `src/touch.gd`, `src/bot.gd`, `src/art/painter.gd`, `tools/checks.gd`, `tools/verify.gd`, `tools/replay_test.gd`, `tools/walk_test.gd`, `tools/touch_test.gd`, `tests/`, `verify`, `project.godot`(main_scene, aspect), `.claude/settings.json`, `CLAUDE.md`, `docs/PRINCIPLES.md`, `docs/shots/stage0.png`.
