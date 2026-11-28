# 그림 A9: 맵 오브젝트

`docs/shots/map-objects.md`가 부른 이름과 상태를 그렸다. `src/art/sprites.gd`와 `docs/shots/`만 고쳤다. 모두 통짜 그림(`SPRITES`)이라 코드가 이름으로 바로 쓴다.

규칙: 바닥 장식보다 한 단계 밝고 작은 반짝임이 있다. 외곽선은 요괴의 검은 보라(`k`)가 아니라 어두운 갈색·먹색(`n`, `N`)이라 요괴보다 조용하다. "쓸 수 있음" 고리는 그림에 없다(코드가 그린다).

상태 그림: `art9_jar.png`, `art9_shrine.png`, `art9_kiln.png`, `art9_pool.png`, `art9_bellows.png`, `art9_cauldron.png`, `art9_lamp.png`.
장소 바닥 위(3배): `art9_on_sut0.png`, `art9_on_sut2.png`, `art9_on_naru0.png`, `art9_on_naru2.png`, `art9_on_sbr0.png`, `art9_on_sbr2.png`, `art9_on_jeo.png`.

## 이름, 크기, 발

| 오브젝트 | 프레임 | 크기 | 발 | 메모 |
|---|---|---|---|---|
| 장독 | `obj_jar_ready0..1`, `obj_jar_break0..2`, `obj_jar_broken` | 20×22 | (10, 21) | `ready1`은 반짝임. `break0` 금이 가며 들썩, `1` 터짐, `2` 조각이 내려앉음 |
| 성황당 돌탑 | `obj_shrine_ready0..3`, `obj_shrine_pray0..1`, `obj_shrine_used` | 28×36 | (14, 35) | 꼭대기 나뭇가지의 오색 천(빨강·노랑·파랑·초록·흰색)이 흔들린다. `pray`는 돌에 빛이 아래에서 위로 차오른다. `used`는 천이 늘어지고 돌이 어두워진다 |
| 숯가마 | `obj_kiln_ready`, `obj_kiln_warn0..2`, `obj_kiln_burst0..2`, `obj_kiln_cool` | **48×40** | (24, 39) | 제안(지금 그림 42×25)보다 크다: 터지는 불이 들어가야 해서다. 여덟 장 모두 같은 캔버스라 그대로 바꿔 끼우면 된다. `obj_kiln_ready`를 새로 그렸으니 `sut_kiln` 대신 쓰면 된다(입구가 크고 밝다). `sut_kiln`처럼 발을 아래에서 6줄 위(24, 33)에 두면 입구 앞에 선다 |
| 물웅덩이 | `obj_pool_ready0..3`, `obj_pool_frozen`, `obj_pool_cool` | 68×38 | 가운데 (34, 19) | 바닥에 누운 그림이라 발이 아니라 **가운데**를 자리에 맞춘다. 반투명(새 팔레트). `cool`은 물이 줄고 젖은 자국이 남는다 |
| 풀무 | `obj_bellows_ready`, `obj_bellows_blow0..2`, `obj_bellows_cool` | 28×20 | (14, 19) | 주둥이가 오른쪽. 바람 방향이 왼쪽이면 뒤집어 그린다. `blow`는 가죽이 눌리고 주둥이 앞에 바람 점 |
| 쇳물 통 | `obj_cauldron_ready0..1` | 24×26 | (12, 25) | 끓는 쇳물 |
| | `obj_cauldron_tip0..2`, `obj_cauldron_cool` | **34×26** | (12, 25) | 오른쪽으로 넘어져 쇳물이 흐르기 때문에 오른쪽으로 10픽셀 넓다. 발은 그대로 (12, 25)라 왼쪽 위 모서리를 같은 자리에 두면 된다 |
| 돌장승 | `obj_lamp_ready`, `obj_lamp_lit0..3`, `obj_lamp_cool` | **17×34** | (8, 33) | `jeo_jangseung`(13×24) 머리에 쇠 등잔을 얹었다. `lit`은 불꽃과 불빛 받은 얼굴(눈이 노랗게), `cool`은 연기 한 줄. `obj_lamp_ready`는 불 없는 등잔이 있는 장승이다: 오브젝트 자리에 `jeo_jangseung` 대신 쓰면 장식 장승과 구별된다 |

프레임 길이는 `map-objects.md`의 제안 그대로 쓰면 된다(그림에 `*_TIMING`은 두지 않았다. 코드가 정한다).

## 새 팔레트
`ò ó ô` 웅덩이(물, 깊은 곳, 잔물결), `ù ú` 얼음(밝음, 그늘), `û` 따뜻한 빛 점.

## 하지 않은 것
- 정령 아이콘의 특성 표시는 그리지 않았다(선택 항목). `sprites.gd`에 특성 표시 그림이 따로 없었다.
- 게임 안에서 찍은 화면은 없다. 코드가 아직 단순한 모양을 그리기 때문이다. 바닥 위 모습은 `art9_on_*.png`로 대신했다.
- 풀무가 일곱 가운데 가장 덜 또렷하다(작은 나무 상자처럼 보인다). 게임에서 걸리면 크기를 키우는 쪽이 낫다.
