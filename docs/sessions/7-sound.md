# 7단계: 소리 (초안)

> 초안이다. 6단계가 끝나면 다듬는다. 다른 단계와 겹치는 파일이 적어서 더 일찍 돌려도 된다.

---

era2-game의 구현 7단계를 맡아 줘(`C:\workspace\era2-game`, main). 먼저 `CLAUDE.md`, `docs/PRINCIPLES.md`, `docs/DECISIONS.md`, `docs/CONCEPT.md`의 "소리와 음악"을 읽고, 참고 구현 `C:\workspace\era-game`의 `src/audio/music.gd`, `src/audio/sfx.gd`, `src/art/juice.gd`, `tools/music_wav.gd`와 그 DECISIONS 항목을 본다.

**할 일**: 코드로 굽는 국악풍 음악. 상황별 곡(주막, 원정 초반, 깊은 구간, 보스, 저승 어귀)과 넘어가기, 체력 30% 아래의 겹, 짧은 가락. 효과음(장비마다 공격음, 정령마다 맞는 소리, 부적, 편전, 도깨비 웃음). 음악은 효과음보다 작게, 예고 때 물러남, 웹은 첫 입력 뒤, 음악만 끄는 단추. 곡은 상황 이름으로 불러 나중에 녹음 음원으로 갈아 끼울 수 있게 한다.

**끝의 기준**: `./verify` 통과와 출력. 구운 샘플의 길이, 크기, 이음매를 잰 값. 사람이 들어 볼 수 있게 wav로 내보낸다. 브랜치 `stage-7-sound`에서 커밋하고 브랜치를 푸시한다(방향 논의 대화가 합친다). `docs/ROADMAP.md`는 고치지 않는다.
