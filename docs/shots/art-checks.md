# 그림 검사 A5~A8: 지금 기준선 (2026-11-30)

지시서: `docs/sessions/art-checks.md`. 규칙: `docs/PRINCIPLES.md`의 A5~A8. 결정과 이유: `docs/DECISIONS.md` 같은 날짜 항목.
코드: `tools/art_checks.gd`(A5~A7과 A8의 계산), `tools/screen_art.gd`(A8, 창에서 돈다). 기준선: `tools/art_baseline.json`.

## 1. 그림(A5~A7)

화면에 나오는 그림 **3249장**(합친 프레임 + 프레임에 안 쓰이는 격자. 이름은 4090개) 중 **214장**이 셋을 모두 지킨다. 나머지는 기준선에 묶여 나빠지지만 않으면 통과한다.

| 규칙 | 어기는 그림 | 비고 |
|---|---|---|
| A5 외톨이 픽셀 0 | 2971장 | 외톨이 픽셀 합계 236,463 |
| A6 색 ≤ 16 | 1054장 | |
| A6 ΔE < 3인 두 색 없음 | 1730장 | |
| A7 외곽선 한 색 | 2226장 / 배우 그림 2702장 | |
| `PALETTE`의 ΔE < 3 짝(보고만) | 67짝 | 예: `m`과 `(`는 같은 색(#9a78b8), `k`–`3` 1.96, `3`–`M` 1.70, `v`–`μ` 1.72 |

가장 나쁜 그림 10개(점수 = 외톨이 + 16을 넘는 색 + 가까운 색 짝 + 1을 넘는 외곽선 색):

| 그림 | 외톨이 | 색 | 가까운 짝 | 외곽선 색 | 점수 |
|---|---|---|---|---|---|
| `portrait_gb` | 2910 | 32 | 1 | - | 2927 |
| `portrait_chasa` | 1997 | 32 | 0 | - | 2013 |
| `portrait_hwama` | 1699 | 32 | 0 | - | 1715 |
| `portrait_imugi` | 1178 | 32 | 0 | - | 1194 |
| `portrait_swordsman` | 813 | 28 | 0 | - | 825 |
| `portrait_dosa` | 800 | 28 | 0 | - | 812 |
| `portrait_archer` | 708 | 28 | 0 | - | 720 |
| `inn_fore_right` | 699 | 8 | 0 | - | 699 |
| `inn_roof_end` | 436 | 14 | 0 | - | 436 |
| `portrait_nodosa` | 283 | 28 | 0 | - | 295 |

초상화(AI 그림을 줄인 것, A20)와 주막 배경이 맨 위다. 싸움 그림은 갈래마다 지키는 수/전체가 이렇다: 궁수 `ar` 56/283, 도사 `do` 1/281, 검객 `md` 0/220, 차사 `chasa` 3/189, 화마 `hwama` 0/185, 거대 불가사리 `gb0~3` 0/680, 효과 `fx` 20/70, 예고 `warn` 8/8.
궁수(archer-ai 블록)도 0은 아니다. 예: `ar_down_idle0` 외톨이 4(머리 쪽 `ǳ` 한 점, 옷 `Ē`·`I` 세 점), 색 15, 외곽선 1. `ar_rebake.py`는 지킨 픽셀(머리, 활)을 외톨이에서 뺐지만 이 검사는 빼지 않는다.

## 2. 화면(A8, 처음 정의: 몸의 평균 L*. 6절에서 바꿨다)

`draw_test`와 같은 싸움(시드 11, 정예 구간은 검객, 보스 구간과 저승 어귀는 균형용 빌드)을 100스텝마다 맨땅+장식 층과 배우 층으로 따로 그려 잰다. 조명은 넣지 않는다.

| 장소 | 걷는 땅 L* 표준편차(낮을수록 조용) | 배우–둘레 땅 L* 차(높을수록 잘 보임) |
|---|---|---|
| 숯가마골 | 4.1 | 15.7 |
| 물안개 나루 | 3.9 | 20.5 |
| 쇠부리터 | 4.1 | 23.8 |
| 저승 어귀 | 4.7 | 20.9 |

숯가마골의 배우 분리가 가장 낮다(`docs/ART.md` 3절의 "캐릭터의 갈색·올리브색은 땅과 밝기가 비슷하다"와 맞는다). 목표값은 방향 논의에서 정한다. 잰 두 층(숯가마골의 첫 그림, `tools/screen_art.gd -- --save=<폴더>`):

![맨땅과 장식](art_checks_bare_sutgamagol.png)
![배우만](art_checks_actors_sutgamagol.png)

## 3. 두 배경 시트

`godot --headless --path . --script res://tools/art_sheet.gd -- res://docs/shots/art_checks_sheet.png 3 md_swordsman_down --backgrounds`

![밝은 바탕](art_checks_sheet_light.png)
![어두운 바탕](art_checks_sheet_dark.png)

## 4. `./verify` 출력(이 브랜치)

```
art checks: 214 of 3249 pictures meet A5-A7 (the rest held at their baseline); PALETTE has 67 near pairs (reported) (selftest ok)
screen: the walking ground's L* sd / the actors' L* split from the ground round them, by place: sutgamagol 4.1/15.7 mulangae 3.9/20.5 soebu 4.1/23.8 jeo 4.7/20.9
screen: PASS
verify: PASS
```

걸리는 시간: A5~A7이 약 4.5초(일꾼 스레드), A8이 약 11초(창, `--check`에서는 돌지 않는다).

## 5. 넣지 않은 것: 들쭉날쭉과 띠를 잰다면 (제안)

- **들쭉날쭉(jaggies)**: 배우의 외곽선(A7의 테두리 픽셀)을 실루엣을 따라 한 줄로 이어, 가로·세로로 같은 방향이 이어지는 "계단 길이"의 열을 뽑는다. 한 곡선(방향이 바뀌지 않는 구간) 안에서 계단 길이가 단조롭게 줄거나 늘지 않으면(예: 3-1-3, 2-1-2-1-3) 하나로 센다. 직선(같은 길이가 반복되어야 하는 구간)에서 길이가 하나만 다른 것도 센다. 애매한 점: 곡선과 직선의 경계, 1px 돌기가 의도된 디테일인지. 먼저 보고만 하는 숫자로 두고 사람이 맞는지 본 다음 래칫을 거는 순서를 권한다.
- **띠(banding)**: 같은 재질 계열(`SHADE`/`LIGHT`가 잇는 키들)의 색이 2~3개 연달아 같은 폭으로 평행하게 놓인 곳을 찾는다. 각 행과 열에서 색이 바뀌는 자리를 찾고, 이웃한 두 경계선이 같은 모양으로 1px씩 어긋나며 3줄 이상 나란히 가면 띠로 센다. 애매한 점: 일부러 그린 줄무늬(옷의 띠, 단청)와 구분할 수 없다. 그림 쪽 예외 목록이 필요하다.

## 6. A8을 테두리 대비로 바꾼 뒤 (2026-11-30, `claude/art-checks-a8`)

배우 분리를 몸의 평균 L*에서 **실루엣 테두리–바로 바깥 땅(2px)의 L* 차, 하위 사분위**로 바꿨다(이유는 `docs/DECISIONS.md`). 위 2절의 표는 옛 정의다. 같은 싸움, 같은 시드로 잰 장소별 값:

| 검객 | 숯가마골 | 물안개 나루 | 쇠부리터 | 저승 어귀 | 옛 평균 정의로 |
|---|---|---|---|---|---|
| 지금 main(fb4a4c4): 조끼 열고 흰 바지 | **17.8** | **19.7** | **13.2** | **25.5** | 16.5 / 20.9 / 24.4 / 21.0(기준선) |
| 조끼 닫고 장화(d7301a7의 검객 블록만 main에 넣음) | 17.9 | 20.2 | 13.1 | 25.6 | 10.4 / 11.2 / 17.7 / 10.9: 네 장소 모두 실패 |

걷는 땅 L* 표준편차는 둘 다 4.1 / 3.9 / 4.1 / 4.7로 같다. 새 정의로는 닫은 조끼 쪽이 같거나 조금 낫다(쇠부리터 −0.1은 여유 0.2 안). 그러니 조끼를 다시 닫아도 A8은 통과한다. 쇠부리터가 가장 낮다(13.2, 옛 정의로는 가장 높았다). 왜인지는 이번에 보지 않았다.

![조끼 닫고 장화(d7301a7)](art_checks_a8_vest_closed.png)
![지금 main](art_checks_a8_main.png)

새 정의의 `./verify` 줄:
```
screen: the walking ground's L* sd / the actors' silhouette edge L* step off the ground, by place: sutgamagol 4.1/17.8 mulangae 3.9/19.7 soebu 4.1/13.2 jeo 4.7/25.5
screen: PASS
verify: PASS
```
