## Every word the story says, in one place (docs/sessions/6-underworld.md: so they can be gone over at once): the inn
## talks, 저승차사's words, and the codex's lines on each yokai, spirit and gear. docs/CONCEPT.md, 이야기가 시스템을
## 설명하는 방식 and 등장인물 한 줄 사연: a talk opens with each step of a person's line (해금), and one each on the first
## return and the first 저승차사 downed; the big question (where is the earth spirit?) is asked at the end of the MVP.
## The dosa's forbidden art and what the 주모 hides are only hinted at. Pure data: the menu reads it (src/menu.gd).
extends RefCounted

## The inn talks, in the order they come: id, who says it (Config.FOLK), when it opens (unlock: that Config.UNLOCKS
## id bought; runs: that many expeditions brought home; chasa: 저승차사 downed through that many places), its lines.
const TALKS := [
	{ "id": "first_return", "who": "jumo", "when": { "runs": 1 }, "lines": [
		"살아 돌아왔네. 손에 쥔 게 하나뿐이어도 그게 어디야.",
		"쓰러진 자네를 끌어낸 건 내가 아니라 터주신이셔. 장독대에 물 한 그릇 올려 두게.",
	] },
	{ "id": "bob_naru", "who": "bob", "when": { "unlock": "mulangae" }, "lines": [
		"물안개 나루 얘기 들었어? 밤마다 빈 나룻배가 저 혼자 떠난대.",
		"사공들 말로는 물 밑으로 긴 그림자가 지나간다더라. 길은 내가 알지.",
	] },
	{ "id": "jumo_1", "who": "jumo", "when": { "unlock": "card_tier1" }, "lines": [
		"틈에 들어갔다 나온 얼굴이구먼. 비법 몇 가지를 풀어 주지.",
		"우리 집 터주신께서 아끼시는 것들이니 함부로 쓰지 말고.",
	] },
	{ "id": "jumo_2", "who": "jumo", "when": { "unlock": "card_tier2" }, "lines": [
		"어젯밤에도 장독대에서 소리가 났어. 터주신께서 요즘 잠을 못 이루셔.",
		"경계에 금이 간 뒤로 이 집도 예전 같지 않아. 자, 더 센 걸 풀어 주지.",
	] },
	{ "id": "old_dosa", "who": "old", "when": { "unlock": "dosa" }, "lines": [
		"제자 녀석을 데려가게. 재주는 누구보다 있는 아이야.",
		"다만 그 아이가 무엇을 배웠는지는 묻지 말게. 때가 되면 제 입으로 말하겠지.",
	] },
	{ "id": "bob_soebu", "who": "bob", "when": { "unlock": "soebu" }, "lines": [
		"쇠부리터는 버려진 지 오래야. 그런데 요즘 풀무 소리가 다시 난다나.",
		"팔도를 다 돌아봤지만 틈이 이렇게 많이 열린 해는 처음이야.",
	] },
	{ "id": "old_cap", "who": "old", "when": { "unlock": "spirit_cap3" }, "lines": [
		"신령들의 기운이 많이 돌아왔구먼. 이제 더 높이 끌어올릴 수 있을 걸세.",
		"그나저나 내 제자 말일세. 요즘 밤마다 혼자 땅에 무언가를 그리더군. 자네는 모른 척해 주게.",
	] },
	{ "id": "jumo_3", "who": "jumo", "when": { "unlock": "card_tier3" }, "lines": [
		"이건 원래 남에게 보이지 않는 거야. 시어머니께 물려받은 거지.",
		"왜 그렇게 보나. 내가 뭘 숨긴다고? 주막 일이란 원래 다 그런 거야.",
	] },
	{ "id": "first_chasa", "who": "old", "when": { "chasa": 1 }, "lines": [
		"저승차사와 맞섰다고? 그자는 악당이 아니야. 제 일을 할 뿐이지.",
		"그런데 이상하지 않나. 화, 수, 목, 금. 흩어진 신령들이 하나둘 돌아오는데,",
		"땅의 신령, 토는 어디 갔을까. 경계는 원래 땅이 지키는 것인데.",
	] },
]

## 저승차사's words when it falls (docs/CONCEPT.md: it is not a villain; the first time, it says it will come back).
const CHASA := {
	"first": "산 자여, 오늘은 물러나지. 허나 다음엔 데려간다.",
	"again": "명부에서 네 이름은 지워지지 않는다.",
}

## The codex's lines: each yokai (Config.ENEMIES), spirit (Config.SPIRITS) and gear (Config.GEAR).
const CODEX := {
	"dokkaebi": "외뿔에 송곳니를 드러내고 웃는 장난꾸러기. 지면 혼불을 떨구고 달아난다.",
	"bul": "얼굴 달린 작은 불꽃. 떼로 몰려와 닿는 것을 태운다.",
	"sut": "숯 바구니를 진 작은 도깨비. 멀리서 숯을 던진다.",
	"gama": "숯가마를 등에 진 큰 도깨비. 땅을 내리치면 불 고리가 번진다.",
	"hwama": "불 갈기 달린 말. 숯가마골 틈의 주인이다.",
	"mul": "젖은 머리칼 사이로 창백한 손을 뻗는다. 물가에서 사람을 끌어당긴다.",
	"gsd": "처음엔 작은 그림자다. 내버려 두면 자라서 덮친다.",
	"jara": "투구를 쓴 큰 자라. 앞에서 치면 등딱지가 막는다.",
	"imugi": "용이 되지 못한 큰 뱀. 물안개 나루 틈의 주인이다.",
	"bulgasari": "쇠를 먹고 자라는 짐승. 쇠 비늘이 웬만한 칼을 튕겨 낸다.",
	"soe": "쇠 방망이를 든 도깨비. 빙글 돌며 쇳조각을 뿌린다.",
	"pul": "풀무를 든 깡마른 귀신. 바람으로 밀어내고 곁의 요괴를 단단하게 한다.",
	"gb": "쇠 갑옷을 세 겹 두른 불가사리. 쇠부리터 틈의 주인이다.",
	"eod": "검은 안개로 된 사람 모양. 바라볼수록 커진다.",
	"chasa": "검은 갓에 명부와 쇠사슬. 산 사람이 저승에 발을 들이면 데리러 온다.",
	"fire": "불의 신령. 맞은 것을 태운다.",
	"water": "물의 신령. 적을 느리게 하고 끝내 얼린다.",
	"wood": "나무의 신령. 뿌리로 묶고 멀리 밀어낸다.",
	"metal": "쇠의 신령. 맞은 적에서 곁의 적으로 사슬이 튄다.",
	"fan": "넓게 휘두르는 신물. 기술이 넓어진다.",
	"norigae": "세 갈래 노리개. 기술이 여러 갈래로 나뉜다.",
	"knife": "작은 칼 신물. 기술이 꿰뚫고 지나간다.",
	"bell": "흔들면 맑게 우는 방울. 기술이 빨라진다.",
}
