# 개발 원칙: 프롬프트가 아니라 결정론으로

> 목표: **같은 입력이면 같은 게임, 같은 규칙이면 같은 코드.** 규칙은 글이 아니라 실행되는 검사로 지킨다.
> `../era-game/docs/PRINCIPLES.md`에서 era2-game에 맞는 것을 가져왔다. 무엇을 가져오고 뺐는지는 `docs/DECISIONS.md`의 첫 항목에 있다. 바꿀 때는 `docs/DECISIONS.md`에 이유를 남긴다.

## 0. 신뢰의 위계
| 순위 | 층 | 예 |
|---|---|---|
| 1 | 설계 | 시뮬레이션은 노드가 아닌 순수 데이터(`RefCounted`)라서 엔진 입력·시계·물리에 손댈 수 없다 |
| 2 | 실행되는 검사 | `tools/checks.gd` 규칙, 걷기·조작 테스트, 리플레이 테스트, 훅 |
| 3 | 글 | `CLAUDE.md`, 이 문서 |

새 규칙은 1 → 2 → 3 순서로 둘 곳을 찾는다. 같은 실수가 두 번 나오면 검사가 없는 문제다.

## 1. 구조
- `src/sim/`: 시뮬레이션. `World.step(input_frame)` 한 번이 고정 스텝 하나다. 노드도, 엔진 입력도, 시계도 없다. `config.gd`는 숫자 표, `rng.gd`는 유일한 무작위, `input_frame.gd`는 한 스텝의 입력(누르고 있는 것, 이번 스텝에 누른 것, 스틱 방향 번호), `player.gd`는 검객.
- `src/main.gd`: 엔진과 시뮬레이션 사이의 유일한 다리. 키·패드 사건을 `InputFrame`으로 바꾸고, `_physics_process`(60 Hz)마다 `world.step`을 부르고, 화면이 그릴 때마다(`_process`) 월드를 읽어서 그린다(걸음 사이는 `src/art/motion.gd`). 판마다 쓸 시드도 여기서 정한다(`fresh_seed`: 시계 둘을 섞은 1~999999. `--seed=N`이나 봇이면 정해진 시드). 시뮬레이션은 시드를 받기만 한다. 일시정지는 월드 밖의 일이다(멈춘 동안 스텝을 부르지 않는다).
- `src/screen.gd`: 960×540 전장을 창에 맞추는 규칙. 16:9 고정에 남는 곳은 띠, 2배 이상 들어가면 정수 배율, 그보다 작으면 소수 배율(`--sharp`이면 1배 이상에서 정수).
- `src/touch.gd`: 휴대폰의 터치 조작(엄지가 닿는 곳에 생기는 스틱, 공격·기술·회피 버튼, 일시정지 버튼). 버튼은 키와 같은 동작 이름으로, 스틱은 방향 번호(`InputFrame.stick`, 정수라 리플레이가 정확하다)로 바꿔 `main.gd`에 넘긴다. 패드의 왼쪽 스틱도 같은 방향 번호가 된다(`Main.pad_steer`).
- `src/sim/enemy.gd`: 적(`Config.ENEMIES`: 도깨비, 단단함 시험용 불가사리). 다가가서 예고 뒤에 내리치고, 예고 전에 맞으면 비틀거리며 공격이 끊기고 예고 뒤에는 끝까지 나가며, 체력이 낮으면 도망친다. 정령 효과(화상, 둔화, 얼음, 묶임)를 지닌다. `world.gd`는 구간 하나: 시드에서 뽑은 웨이브, 투사체·화살비·부적진, 모든 타격이 지나는 `strike`(옵션, 정령, 상극, 단단함), 타격 멈춤(`freeze`), 끝(`clear`, `dead`).
- `src/sim/skill.gd`: 스킬을 부품으로 조립한다(캐릭터의 기본형 × 장비 형태 칸 × 공명 자리 × 장비 옵션 × 정령 레벨과 개성). 결과는 숫자만 든 사전이고 월드가 종류(`melee`, `rush`, `shot`, `rain`, `seal`)대로 돌린다. 조합마다 코드를 쓰지 않는다. `build.gd`는 빌드(캐릭터와 두 칸)를 실행 인자 `--build=`에서 읽는다. 카드(`World.cards`)도 같은 조립의 마지막 층이다(`_cards`). `world.gd`는 원정 하나: 5구간과 보스, 구간마다 정예, 카드 제안과 칸·레벨·결합·다시 뽑기 규칙, 적의 공격(예고 무늬 원·고리·직선·부채꼴, 던진 숯, 타는 자리).
- `src/bot.gd`: 월드를 읽고 사람이 낼 `InputFrame`을 돌려준다. 월드를 바꾸지 않는다. 예고에서 피하고, 무리에서 구르고, 조금 먼 적에 돌진하고, 가까운 적을 벤다.
- `src/hud.gd`: HUD(체력, 구간 진행, 보스 체력)와 두 화면(강화 카드 고르기, 원정 결과). 글자는 Label로, 픽셀 폰트(`assets/fonts/` Galmuri, OFL)로 쓴다. `src/main.gd`가 카드 화면의 키·클릭을 월드가 아는 `pick_N`, `reroll`로 바꾼다.
- `src/sim/profile.gd`: 원정 사이에 남는 것(인연, 해금, 가방, 도감, 준비한 빌드, 설정, 드롭 rng). 순수 데이터다. 원정마다 드롭 시드를 World에 주고, 귀환(`return_from`)과 합치기·녹이기·다시 뽑기·해금의 규칙을 갖는다. `src/save.gd`가 그것을 `user://profile.json`에 쓰고 읽는다(버전, 옆에 쓰고 이름 바꾸기, 모르는 항목 지키기, 못 읽는 파일 옮겨 두기: era-game의 records.gd를 따름). 시뮬레이션 밖이다.
- `src/menu.gd`: 원정 사이의 화면(주막, 원정 준비, 가방, 도감, 설정). Profile의 규칙으로만 바꾸고, 바뀔 때마다 main.gd가 저장한다.
- `src/art/`: 그림. `sprites.gd`는 글자 격자로 그린 스프라이트(글자 하나가 픽셀 하나, 그림 세션이 고친다), `painter.gd`는 월드를 읽어서 어떤 그림을 어디에 그릴지 정한다(8방향, 프레임마다 다른 길이, 조준 각도로 돌린 칼 궤적, 하얀 번쩍임, 바닥 예고). `motion.gd`는 걸음 사이의 그림을 맡는다(이전 걸음과 지금 걸음 사이의 자리, 화면의 작은 기울기, 방향 붙들기, 이무기 마디, 눌림과 흔들림. 월드를 읽기만 한다). `light.gd`는 전장의 조명을 맡는다(장소와 깊이의 색, 빛나는 것마다의 점광원과 빛 번짐. 숫자는 그 파일의 표 `AMBIENT`와 `GLOWS`. 월드를 읽기만 하고, 예고와 HUD는 조명을 받지 않는다). `decor.gd`는 지나갈 수 있는 장식이 어디에 놓이는지 정한다(시드와 구간의 해시. 가장자리는 빽빽하게, 가운데는 낮은 것만 듬성하게. 월드에는 없다). `weather.gd`는 장소의 공기를 맡는다(비, 재와 불티, 불똥, 구름 그림자. 표 `AIR`와 `CLOUDS`. 상태를 갖지 않고 스텝 수만으로 자리를 정한다). `effects.gd`는 `world.events`를 읽어 불꽃·먼지 입자와 화면 흔들림을 만든다(자기 생성기를 쓰고 월드 rng를 쓰지 않는다).
- `src/audio/`: 소리. `synth.gd`는 코드로 만든 악기, `music.gd`는 상황별 곡(장단과 음계의 글자 줄, 상황 → 곡을 고르는 한 곳 `SOURCES`, 박에 맞춰 넘어가기, 겹, 물러나기), `sfx.gd`는 효과음과 `world.events`를 듣는 `Ears`, `sound.gd`는 플레이어들(`main.gd`가 `after_step`과 `frame`만 부른다). 월드를 읽기만 한다(D4).
- `tools/`: 검사, 테스트, 리플레이. `./verify`가 입구다.

## 2. 게임 결정론 (D)
| ID | 규칙 | 지키는 장치 |
|---|---|---|
| D1 | 무작위는 전부 `world.rng`(`src/sim/rng.gd`)에서. `randf()`·`randi()`·새 `RandomNumberGenerator` 금지 | check D1 + 리플레이 |
| D2 | 시뮬레이션은 시계를 읽지 않는다. 시간은 `Config.STEP`과 `world.time`뿐 | check D2 + 리플레이 |
| D3 | 엔진 타이머·`await` 금지. 나중 일은 `world.later(초, callable)` | check D3 |
| D4 | 그리기는 월드를 읽기만 한다 | 설계(시뮬레이션이 그리기를 모름) + 글. 검사 후보 |
| E1 | 화면이 알아야 할 일(타격, 처치, 피격, 예고, 내리침…)은 그 스텝의 `world.events`에 적는다. 규칙은 events를 읽지 않는다 | 리플레이 테스트(처치 사건 수 = 처치 수, 피격 사건 수 = 잃은 체력) + 글 |
| D5 | 고정 스텝 1/60. `project.godot`의 `physics_ticks_per_second`가 `Config.STEP`과 맞는다 | check D5(`Checks.project`) |
| D6 | 누른 키는 정확히 한 스텝에만 `pressed`. OS 키 반복은 새 입력이 아니다 | `main.gd` 구조, 터치는 `touch_test`의 한 번 눌림 |
| S1 | `src/sim/` 파일은 `extends RefCounted`이고 노드·씬 트리·`Input`을 쓰지 않는다 | check S1 |

Godot 내장 물리(`CharacterBody2D`, `move_and_slide`)는 게임 규칙에 쓰지 않는다. 판정은 시뮬레이션이 직접 계산한다.

## 3. 일관성 (C, N, A, V, B)
| ID | 규칙 | 지키는 장치 |
|---|---|---|
| C1 | 글자는 UI다. 월드에 `draw_string` 하지 않고 `Label` 같은 Control에 쓴다 | check C1 |
| C5 | 꼼수를 정당화하는 주석 금지(`hack`, `for now`, `workaround`…) | check C5 |
| N1 | 튜닝 숫자는 `src/sim/config.gd`의 표에 둔다 | 글. 검사 후보 |
| A1 | 스프라이트 격자는 줄 너비가 같고 모든 글자가 `PALETTE`에 있고, 프레임의 부품은 그려져 있고 캔버스를 넘지 않는다 | `Sprites.problems()` (`./verify`의 art 줄) |
| A2 | 화면이 이름으로 찾는 그림(검객 다섯 방향의 모든 동작, 도깨비 세 방향, 칼 궤적과 돌진 줄)은 전부 그려져 있다. 그림 세션이 이름을 바꾸면 여기서 잡힌다 | `Painter.problems()` (`./verify`의 art 줄) |
| A3 | 그림에 묶인 전투 시간(세 캐릭터의 기본 주 공격과 보조 기술이 나가는 스텝과 길이, 구르기, 피격, 모든 적 공격의 길이와 예고: 일반 0.4초, 정예는 더 길게, 보스는 앞에 멈춤(`pre`)을 더해 0.8초 이상)은 그 그림의 프레임 길이(`Sprites.MD_TIMING`, `DOK_TIMING`)와 같다. 칼이 닿는 스텝과 칼이 보이는 프레임이 어긋나지 않게 | `Painter.timing_problems()` (`./verify`의 art 줄, 자체 bad/good은 `walk_test`의 `_a3`) |
| A4 | 화면에 쓰는 글자(`src/`의 문자열에서 ASCII가 아닌 것, 그림 격자인 `sprites.gd`와 `# fonts-ok` 줄은 빼고)는 전부 픽셀 폰트에 있다 | `Hud.font_problems()` (`./verify`의 fonts 줄, 자체 bad/good 포함) |
| A5 | 외톨이 픽셀 없음: 화면에 나오는 그림(합친 프레임, 프레임에 쓰이지 않는 격자)에서 8이웃 어디에도 같은 색이 없는 불투명 1px는 0개. 일부러 둔 1px(눈의 빛)는 `ArtChecks.KEEP`에 그 그림 이름, 자리, 이유로 | `tools/art_checks.gd`(`./verify`의 art checks 줄, 자체 bad/good 포함). 래칫: 기준선 `tools/art_baseline.json`에 있는 그림은 그 값보다 나빠지면 실패, 없는 그림은 0 |
| A6 | 한 프레임의 불투명 색은 16개 이하, 그중 Lab ΔE(CIE76) < 3인 두 색은 없음. `PALETTE` 전체의 ΔE < 3 짝은 보고만 한다 | 같은 곳, 같은 래칫 |
| A7 | 배우 그림(`Painter.actor_art()`: 캐릭터, 요괴, 정예, 보스, 주막 사람)의 실루엣 바깥 테두리(투명이나 캔버스 밖과 4방향으로 닿는 불투명 픽셀)는 한 색 | 같은 곳, 같은 래칫 |
| A8 | 걷는 땅은 낮게, 배우는 높게: 장소마다 `draw_test`의 싸움에서 걷는 가운데(전장에서 `Decor.MIDDLE_IN`만큼 안쪽) 맨땅과 장식의 L* 표준편차, 그리고 배우 실루엣의 바깥 테두리 픽셀과 그 바로 바깥 땅(2px 고리) 픽셀의 L* 차를 쌍마다 구한 하위 사분위(테두리의 가장 약한 4분의 1이 얼마나 읽히나). 몸 전체의 평균 밝기는 재지 않는다: 진한 외곽선과 어두운 옷이 벌점이 되었다(`docs/DECISIONS.md` 2026-11-30 A8). 목표값은 아직 없다(방향 논의) | `tools/screen_art.gd`(`./verify`의 screen 줄, 창에서 돈다: headless는 그린 것을 읽을 수 없다). 기준선보다 0.2 넘게 나빠지면 실패, 두 번 재서 같아야 한다. 자체 bad/good은 `ArtChecks.screen_selftest`(어두운 외곽선을 두른 어두운 옷은 중간 밝기 땅에서 통과, 외곽선 없이 땅 색인 몸과 테두리가 땅 색인 몸은 실패) |
| R1 | 전투 규칙을 더하면 그 규칙을 보여 주는 장면을 `tools/rules_test.gd`(원정·카드·숯가마골 요괴는 `tools/expedition_test.gd`, 5단계의 장소·요괴·보조 캐릭터·공명은 `tools/content_test.gd`, 6단계의 저승 어귀·이야기는 `tools/underworld_test.gd`)에, 스킬 부품(형태 칸, 정령, 개성, 옵션)을 더하면 그 부품의 테스트를 `tools/parts_test.gd`에 더한다 | 장면 테스트(`./verify`의 rules 줄) + 글 |
| V1 | `project.godot`의 뷰포트가 `Config.VIEW`(960×540)와 같다 | check V1(`Checks.project`, 자체 bad/good 포함) |
| B1 | `src/`와 `tools/`의 스크립트는 전부 컴파일된다. 리플레이가 부르지 않는 화면 쪽 스크립트도 포함 | check B1 |

예외는 그 줄 끝에 `# check-ok: <이유>`. 이유 없는 예외는 받지 않는다.
A5~A8의 기준선은 골든처럼 손으로 고치지 않는다(`.claude/settings.json`의 deny). 그림이 좋아지면 `./verify --update-art-baseline`이 그 그림의 줄을 지금 값으로 낮춘다(올리지는 않는다). 이름을 바꾼 그림은 새 그림이라 기준을 지켜야 한다.

## 4. 완료의 정의 (G)
- G1. `./verify`가 통과해야 끝난 것이다(규칙 + 검사 자체 테스트 + 스프라이트 격자와 화면이 찾는 그림 + 걷기와 그려지는 모습(`tools/walk_test.gd`) + 조작과 배율(`tools/touch_test.gd`) + 규칙 장면(`tools/rules_test.gd`) + 스킬 부품(`tools/parts_test.gd`) + 원정 장면(`tools/expedition_test.gd`) + 반복 구조 장면(`tools/loop_test.gd`: 저장 파일의 왕복과 옛 버전 포함) + 새 장소와 공명 장면(`tools/content_test.gd`) + 저승 어귀와 이야기 장면(`tools/underworld_test.gd`) + 소리 장면(`tools/sound_test.gd`) + 부드러운 움직임 장면(`tools/smooth_test.gd`) + 글자와 폰트 + 그림 검사 A5~A8(기준선 래칫) + 사건 대조(빌드 넷이 세 장소에서 원정을 끝까지 하는 리플레이) + 리플레이 2회 비교 + 골든 비교).
- G2. 게임플레이가 바뀌면 `./verify --update-golden`으로 일부러 다시 기록하고 DECISIONS에 남긴다. 골든 직접 편집은 막혀 있다(`.claude/settings.json`의 deny).
- G3. 말이 아니라 증거. 검사 출력, 렌더한 프레임, 리플레이 결과를 보여준다.
- G4. 검사도 검사한다. 규칙마다 `bad`/`good` 줄이 있고 `./verify`가 매번 자체 테스트를 돌린다. B1만 예외다(깨진 스크립트를 부르면 통과하는 실행에도 오류 줄이 찍힌다). B1은 심어 본 오류로 확인했다(`docs/DECISIONS.md`).
- G5. `./verify`가 도는 동안 난 실행 중 스크립트 오류(`SCRIPT ERROR`)는 어디서 났든 실패다. GDScript 함수는 오류가 나면 멈추고 빈 값을 돌려주므로, 터진 테스트는 `[]`를 돌려주어 통과한 것처럼 보인다. `tools/verify.gd`의 `ScriptErrors`(Godot `Logger`)가 오류를 듣고, `./verify` 셸 스크립트도 출력에 `SCRIPT ERROR` 줄이 있으면 실패시킨다. 심어 본 오류로 확인했다(`docs/DECISIONS.md`).
