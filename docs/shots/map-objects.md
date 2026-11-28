# 맵 상호작용: 그림 세션이 그릴 것

코드는 지금 아래 오브젝트를 단순한 모양으로 그린다(`src/art/painter.gd`의 `_prop`). 숯가마(`sut_kiln`)와 돌장승(`jeo_jangseung`)은 이미 있는 그림을 쓴다. 그림이 생기면 코드가 이름으로 찾아 바꿔 쓴다. 이름과 상태는 아래와 같다. 크기는 지금 판정(반지름, `Config.OBJECTS`)에 맞춘 제안이다. 발은 맨 아래 줄 가운데다.

비교 화면: `objects_jar.png`, `objects_shrine.png`, `objects_kiln.png`, `objects_pool.png`, `objects_bellows.png`, `objects_cauldron.png`, `objects_lamp.png`.

| 오브젝트 | 이름 | 크기(제안) | 상태와 프레임 |
|---|---|---|---|
| 장독 (모든 곳) | `obj_jar_<state>` | 20×22 | `ready0..1`(멀쩡함, 가끔 반짝), `break0..2`(깨지는 순간, 3·3·5틱), `broken`(남은 조각) |
| 성황당 돌탑 (모든 곳, 원정에 한 번) | `obj_shrine_<state>` | 28×36 | `ready0..3`(돌 위 오색 천이 흔들림, 8틱씩), `pray0..1`(서 있는 동안 빛이 차오름), `used`(천이 내려앉음) |
| 숯가마 (숯가마골) | `sut_kiln` 그대로 + `obj_kiln_<state>` | 지금 그림 | `warn0..2`(입구에서 불이 부풀어 오름, 예고 0.6초에 맞춰 12틱씩), `burst0..2`(터짐, 4·4·6틱), `cool`(검게 식은 입구) |
| 물웅덩이 (물안개 나루) | `obj_pool_<state>` | 68×38 | `ready0..3`(잔물결, 10틱씩), `frozen`(수 정령으로 쳐서 언 판), `cool`(얕아진 물) |
| 풀무 (쇠부리터) | `obj_bellows_<state>` | 28×20 | `ready`, `blow0..2`(가죽이 접히며 바람, 3·3·6틱), `cool` |
| 쇳물 통 (쇠부리터) | `obj_cauldron_<state>` | 24×26 | `ready0..1`(끓는 쇳물), `tip0..2`(넘어짐, 4·4·6틱), `cool`(빈 통이 누워 있음). 쇳물 웅덩이는 `fx_molten0..2`를 쓴다 |
| 돌장승 (저승 어귀) | `jeo_jangseung` 그대로 + `obj_lamp_<state>` | 지금 그림 | `lit0..3`(머리 위 등불, 6틱씩), `cool`(꺼진 장승) |

- 모든 오브젝트의 "쓸 수 있음" 표시는 코드가 발밑에 옅은 고리로 그린다(그림에 넣지 않는다).
- 숯가마와 장승은 바닥의 장식 소품으로도 쓰인다. 오브젝트 자리와 장식 자리를 그림으로 구별할 필요는 없다(발밑 고리가 구별한다).
