# 0단계: 뼈대 옮기기

아래를 새 세션에 그대로 붙여 넣는다.

---

era2-game(`C:\workspace\era2-game`, GitHub `KHWook/lego1`, 기본 브랜치 main)의 구현 0단계를 맡아 줘. Godot 4.7, GDScript로 만드는 실시간 탑다운 액션 수집 로그라이트야.

**먼저 읽을 것**
- `docs/CONCEPT.md` 전체. 특히 "조작", "화면과 그림"(배율과 비율), "구조에 미치는 영향".
- `docs/ROADMAP.md`의 "진행 방식"과 0단계 줄.
- 참고 구현: `C:\workspace\era-game`. 읽기만 하고 고치지 마. `CLAUDE.md`, `docs/PRINCIPLES.md`, `docs/DECISIONS.md`, `verify`, `tools/verify.gd`, `tools/checks.gd`, `tools/replay_test.gd`, `tests/`, `src/sim/`(world, input_frame, rng, config, player), `src/bot.gd`, `src/touch.gd`, `src/main.gd`, `.claude/settings.json`.

**할 일**: era-game의 구조를 era2-game으로 옮기되, 옛 게임의 규칙(횃불, 연료, 장작, 밤, 강화 카드, 적)은 가져오지 않는다.
1. 결정론 시뮬레이션: `src/sim/`에 고정 스텝 World, InputFrame(held/pressed, 끊어진 방향의 스틱), 시드 rng, config. 화면은 시뮬레이션을 읽기만 한다.
2. 플레이어: 검객 하나가 WASD/방향키, 패드 왼쪽 스틱, 터치 스틱으로 걷는다. 행동 이름은 CONCEPT의 조작 표대로 정해 둔다(`attack`, `skill`, `dodge`, `pause`). 이번 단계에서 움직이는 것은 걷기뿐이고, 나머지는 입력만 받아 둔다.
3. 검사: `./verify`(규칙 검사 + 셀프테스트 + 리플레이), `./verify --check`, `./verify --update-golden`. `tools/checks.gd`에서는 era2-game에도 맞는 규칙만 가져오고, 맞지 않는 것은 빼고 그 이유를 DECISIONS에 적는다. 걷기만 하는 대본으로 골든 리플레이를 하나 만든다.
4. 봇: 들판을 돌아다니는 정도의 봇 틀(`--bot`). 전투 AI는 1단계에서 한다.
5. 화면: 960×540. 배율은 2배 이상 들어가면 정수, 그보다 작으면 소수(설정 "선명하게"로 정수만). 16:9 고정에 남는 곳은 띠. 바닥은 단색이나 간단한 무늬여도 된다.
6. 그림: 검객은 이미 `src/art/sprites.gd`에 있다(`md_swordsman_{down,up,side}_{idle0,idle1,walk0..3}`, 40×44, 옆모습은 왼쪽을 볼 때 뒤집는다). `frames()`가 부품을 조립하고 `Sprites.image(name)`이 그림을 만든다. **`src/art/sprites.gd`는 고치지 마**(그림 세션이 같은 때 이 파일을 고친다). 그림을 그리는 코드(painter)는 새 파일로 만든다.
7. 프로젝트 문서: `CLAUDE.md`(era-game 것을 era2-game에 맞게), `docs/PRINCIPLES.md`(가져온 규칙 id 설명), `docs/DECISIONS.md`(첫 항목: 무엇을 가져오고 무엇을 뺐는지와 이유), `.claude/settings.json`(편집 뒤 `./verify --check` 훅).
8. pstack이 켜져 있으면 `/pstack:poteto-mode`로 시작해. pstack과 이 저장소의 검사가 다르면 검사가 이긴다.

**하지 않을 것**: 전투, 적, 카드, 저장(Profile), 메뉴 화면, 소리.

**끝의 기준**
- `./verify`가 통과하고, 그 출력을 보여 준다.
- `godot --path .`로 켜면 검객이 네 방향으로 걷고, 걷기와 서 있기 동작이 나온다. `--bot`이면 봇이 걷는다. 한 장면을 찍어 `docs/shots/stage0.png`로 남긴다.
- 브랜치 `stage-0-skeleton`에서 커밋하고 브랜치를 푸시한다. main에는 직접 합치지 않는다(방향 논의 대화가 확인하고 합친다).
- `docs/ROADMAP.md`는 고치지 않는다(상태 표는 방향 논의 대화에서 고친다).
- 방향을 정해야 하는 질문이 생기면 혼자 정하지 말고 `docs/CONCEPT.md`의 "아직 열린 것"에 적어 줘.
