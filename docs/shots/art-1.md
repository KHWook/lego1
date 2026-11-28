# 그림 A1: 검객 전투 동작과 도깨비

코드 1단계가 가져다 쓸 프레임 이름. 모두 `Sprites.image(이름)`으로 연다. 비교 이미지는 이 폴더의 `art1_*.png`.

## 크기와 기준점
- 검객 기본 프레임은 40×44다. **공격(`attack*`)과 돌진(`dash*`)만 56×48**이다. 칼이 몸 밖으로 나가서 넓혔다. 40×44 캐릭터가 (8, 4)에 앉아 있어서 **바닥 가운데가 같다**(가로 가운데, 맨 아래 줄). 바닥 가운데로 맞춰 그리면 크기가 달라도 발이 흔들리지 않는다.
- 도깨비는 모두 32×32.
- 옆모습은 오른쪽을 본다. 왼쪽은 좌우로 뒤집어 쓴다.

## 검객 (`md_swordsman_<view>_<pose>`, view = down / up / side)
| 동작 | 프레임 | 메모 |
|---|---|---|
| 주 공격(환도 반원 베기) | `attack0` 예비, `attack1` `attack2` 베기, `attack3` 거두기 | 앞: 오른손이 화면 왼쪽 위에서 앞을 지나 오른쪽으로. 뒤: 반대 방향. 옆: 위에서 아래로 |
| 보조 기술(발도 돌진) | `dash0` 칼자루를 잡고 낮게, `dash1` 뽑아 지나간 뒤 칼이 뒤로 | 몸이 2픽셀 낮다 |
| 회피(구르기) | `roll0` `roll1` `roll2` 구르는 공, `roll3` 일어나는 웅크림 | 갓 챙이 공 밖으로 나와서 검객으로 읽힌다 |
| 피격 | `hit` (세 방향) | 1픽셀 들리고 팔이 벌어진다. 흰 번쩍임은 코드에서 |
| 쓰러짐 | `down_fall0` 무릎, `down_fall1` 누움(갓이 벗겨짐) | 앞모습만 |

기존 서기·걷기(`idle0..1`, `walk0..3`)는 그대로다.

## 칼 궤적과 속도선 (이펙트, 별도 그림)
흰색 바탕이다. 정령 속성 색은 코드에서 곱해서(modulate) 입힌다. 반투명 글자 `:` `;`가 새로 PALETTE에 있다.

| 이펙트 | 쓰는 프레임 | 놓는 곳(56×48 공격 프레임의 왼쪽 위 기준) | 그리는 순서 |
|---|---|---|---|
| `fx_slash_down0/1/2` | `down_attack1/2/3` | (2, 34) | 캐릭터 위 |
| `fx_slash_up0/1/2` | `up_attack1/2/3` | (2, 8) | 캐릭터 아래 |
| `fx_slash_side0/1/2` | `side_attack1/2/3` | (28, 18) | 캐릭터 아래 |
| `fx_dash_vert` | `down_dash1` / `up_dash1` | (20, −8) 위 / (20, 40) 아래 (지나온 쪽) | 캐릭터 아래 |
| `fx_dash_side` | `side_dash1` | (−6, 22) 뒤쪽 | 캐릭터 아래 |

호의 가운데는 캐릭터 허리(40×44 기준 (20, 30), 위쪽은 (20, 20))다. 0은 쓸기 시작, 1은 다 쓴 호, 2는 사라지는 꼬리다.

## 도깨비 (`dokkaebi_<view>_<pose>`)
| 동작 | 프레임 |
|---|---|
| 서기 | `down_idle0..1`, `up_idle0..1`, `side_idle0..1` |
| 걷기 | `down_walk0..3`, `up_walk0..3`, `side_walk0..3` |
| 방망이 | `down_attack0` 들어 올림(예고), `down_attack1` 내리침, `down_attack2` 거둠. `side_attack0..2` 같은 순서 |

- `dokkaebi_down`(첫 샘플)은 부품으로 나눴지만 픽셀이 그대로다(나누기 전과 비교함).
- 걸을 때 몸은 위가 아니라 아래로 1픽셀 눌린다. 몸과 다리 사이에 틈이 생기지 않게 하려고서다.
- 뒤에서 공격하는 프레임은 없다(지시문 범위가 앞과 옆이었다). 위로 공격할 때는 `side_attack*`를 쓰거나 A3에서 그린다.

## 새 부품 (조립용, 코드가 직접 쓸 일은 없다)
- 검객: `md_down_torso` `md_up_torso` `md_side_torso`(팔 없는 몸), 팔 `md_arm_rest_l/r` `md_arm_raise` `md_arm_center` `md_arm_across` `md_arm_out`, 옆 팔 `md_side_arm_raise/high/fwd/low/back`, 칼 `sw_up` `sw_up_short` `sw_down_short` `sw_side` `sw_diag_up` `sw_diag_down`, 다리 `md_legs_crouch` `md_side_legs_lunge` `md_side_legs_crouch`, 얼굴 `md_eyes_hurt` `md_eyes_shut` `md_side_eyes_hurt`, 구르기 `md_roll_gat` `md_roll_back` `md_roll_gat_up` `md_side_roll0..2`, `md_shadow`, `md_fallen`.
- 도깨비: `dok_down`(이제 다리와 팔이 빠진 몸), `dok_up`, `dok_side`, 팔 `dok_arm_l/r` `dok_arm_l_up` `dok_arm_l_fwd` `dok_side_arm` `dok_side_arm_up` `dok_side_arm_fwd`, 다리 `dok_legs_stand/step` `dok_side_legs_stand/stride/pass`, 방망이 `dok_club_side` `dok_club_down`.
