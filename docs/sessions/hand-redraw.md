# 검객·도사 손그림: 궁수 3차의 방식으로

> 사용자 의견(2026-11-30): "검객이랑 도사도 작업해 봐 줄래?" 궁수 3차(`docs/shots/archer-rebake.md`의 Round 3)가 지금까지 중 가장 좋았다. AI 원본을 기준으로 삼았고, AI 픽셀을 남기지 않고 220프레임 전부를 손그림 부품(몸, 팔, 엉덩이, 다리, 활)으로 짰다. `docs/ART.md`의 치우침(얼굴과 정체성 부품은 크게, 이 크기에서 안 읽히는 것은 빼기)을 따랐고, 결과는 초록 저고리가 땅에서 떠 보이고 얼룩이 없었다. 같은 방식을 검객과 도사에 쓴다. 두 세션이 나눠 맡는다: **H1** 검객, **H2** 도사.

---

era2-game(`C:\workspace\era2-game`)의 캐릭터 하나를 손그림으로 다시 그려 줘. 맡은 대상은 시작 메시지에 있다(H1 검객 또는 H2 도사).

**먼저 읽을 것**
- `docs/ART.md` 전부. 특히 1절(줄이기는 픽셀 아트가 아니다), 4·5절(디테일의 자리, 실루엣 먼저, 광원 왼쪽 위, 띠·베개 명암 금지).
- `docs/shots/archer-rebake.md`의 Round 3과 `docs/shots/archer_polish_*.png`. 그 방식, 결과, 그리고 그 결과가 화면에서 어떻게 보이는지.
- `C:\workspace\sprite-tools\pilot\ar_rebake3.py`, `hand3_lib.py`, `hand3/*.txt`. 손그림 층을 글자 파일로 두고 부품으로 프레임을 짜는 방식이다.
- 기준 그림: H1은 `docs/shots/ref_ai/swordsman/raw.png`, `swordsman_walk/`, `swordsman_attack/`. H2는 `docs/shots/ref_ai/dosa_f/raw.png`(지금 도사는 무녀풍 여자다)와 `dosa_walk/`. `docs/shots/ref_ai/README.md`의 자기 대상 체크리스트도 함께 본다.
- `docs/PRINCIPLES.md`의 A5~A8과 `docs/shots/art-checks.md`.
- `docs/CONCEPT.md` "화면과 그림"의 시점 규칙(비스듬히 위에서. 원본은 거의 옆모습이니 그 점은 따르지 않는다). 메모리의 실루엣 원칙.

**할 것**
1. 맡은 캐릭터의 모든 동작, 다섯 방향을 손그림 부품으로 다시 짠다. AI 픽셀은 남기지 않는다. 궁수 3차처럼 글자 파일 손그림 층과 짜는 스크립트를 쓴다. 스크립트는 `sprite-tools/pilot/`에 새 이름으로 둔다(H1 `md_hand.py`, `hand_md/`, H2 `do_hand.py`, `hand_do/`). `hand3_lib.py`는 고치지 말고 읽어 쓰거나 복사한다.
2. 판정 기준은 "이 크기에서 원본의 인상을 얼마나 살렸나"다. 실루엣과 정체성 부품을 크게 한다. H1은 갓(비치는 양태), 갓끈 구슬, 칼과 칼집, 남색 조끼와 흰 동정, 소매. H2는 원본 도사의 머리와 모자, 소매, 부채·방울, 허리 소품. 얼굴은 눈 2px 덩어리에 빛 1px를 둔다. 궁수와 머리·얼굴 비율을 맞춰 세 캐릭터가 한 게임처럼 보이게 한다.
3. 팔레트는 16색 이내, 지금 `PALETTE`의 키를 다시 쓴다. 새 키가 꼭 필요하면 자기 블록 바로 옆에 둔다(다른 세션과 겹치지 않게). 외곽선 색은 하나, 광원은 왼쪽 위다.
4. 고칠 때마다 4배 시트와 게임 크기 화면을 렌더해서 직접 보고, 여러 판 돈다. 뒤집어 보기, 밝은·어두운 바탕(`tools/art_sheet.gd --backgrounds`)에서 보기, 한 색 실루엣 보기를 한다.
5. **검사**: A5(외톨이 0), A6(색 ≤ 16, 겹치는 색 없음), A7(외곽선 한 색)를 자기 캐릭터의 모든 프레임에서 지킨다. 일부러 둔 1px는 `ArtChecks.KEEP`에 이유와 함께 넣는다.

**바꾸지 않는 것**: 캔버스 크기, 발 위치, 프레임 이름·수, `*_TIMING`(H1 `MD_TIMING`, H2 `DO_TIMING`/`DOAI_ACTS`)의 동작별 합, 치는 프레임(`painter.gd`의 `FIRES`). 그래야 골든이 그대로다. 자기 캐릭터의 격자 밖은 고치지 않는다. 궁수와 다른 캐릭터가 같이 쓰는 부품이 있으면 고치지 말고 노트에 적는다.

**같은 때 도는 세션과 겹치지 않게**: 두 세션이 `src/art/sprites.gd`의 서로 다른 블록을 고친다. 자기 블록 밖의 줄을 옮기거나 정렬하지 않는다. `tools/art_baseline.json`은 고치지 않는다. 좋아진 그림은 기준선보다 나으니 그대로 통과하고, 기준선은 방향 대화가 합친 뒤 한 번에 낮춘다. 그래서 `./verify --update-art-baseline`은 돌리지 않는다.

**끝의 기준**: `./verify` 통과(골든 그대로, art checks 줄을 보인다). `docs/shots/<H1: swordsman_hand | H2: dosa_hand>_*.png`에 원본 / 지금 / 새것 비교(4배 다섯 방향, 걷기·공격 gif, 게임 크기 크롭). `docs/shots/<swordsman-hand | dosa-hand>.md`에 방법, 몇 판 돌았는지, 게임 크기 판정, 원본에서 못 살린 것. 브랜치 `claude/swordsman-hand` 또는 `claude/dosa-hand`(main에서 새로)에 커밋하고 푸시한다. PR은 열지 않고 `docs/ROADMAP.md`는 고치지 않는다.
