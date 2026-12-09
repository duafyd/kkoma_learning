# 꼬마런닝 · 오늘의 가게

한글·숫자·영어의 그림 카드, 글자·수량 문제, 손가락 쓰기와 과일 가게·빵집을 담은 Galaxy Tab용 학습 놀이입니다. 1.1-rc1의 실행 범위와 확인 결과는 [콘텐츠 개편 실행 기록](docs/workbook/IMPLEMENTATION.md)에 있습니다. 새 채팅에서는 [인수인계](docs/HANDOFF.md)부터 읽습니다.

[새 학습지 APK](https://raw.githubusercontent.com/duafyd/kkoma_learning/development/worksheet/trial/momo-workbook-arm64.apk)

## 이전 설치본 안내


다음 버전의 [기초 학습지 개편 기획](docs/workbook/README.md)에는 만 2~5세 전체 단원과 제작 순서가 있습니다.

만 2~5세가 갤럭시탭에서 모모와 함께 하는 오프라인 학습 놀이입니다. 한글·영어·수학·과일 가게·빵집 중 하나를 골라 시작합니다. 연령마다 다섯 메뉴에 첫 만남, 같이 해 보기, 복습 장면을 세 편씩 담았습니다.

새 채팅에서도 GitHub의 `development/worksheet`에서 인계 문서부터 읽으면 이어서 작업할 수 있습니다. [현재 상태와 인수인계](docs/HANDOFF.md) · [연령별 콘텐츠 기획](docs/AGE_CURRICULUM.md)

## 갤럭시탭에서 놀이 고르기

[1.0-rc7 APK 받기 · 갤럭시탭 arm64](https://raw.githubusercontent.com/duafyd/kkoma_learning/development/worksheet/trial/momo-apple-arm64.apk) · [놀이마당](docs/preview/rc7-home.jpg) · [만 2세 영어](docs/preview/rc7-banana.jpg) · [만 4세 한글](docs/preview/rc7-hangul.jpg)

처음에는 보호자가 만 2~5세 중 아이의 연령을 선택합니다. 다섯 메뉴는 놀이마당에서 각각 바로 열 수 있습니다.

| 메뉴 | 아이가 처음 만나고 이어서 하는 일 |
| --- | --- |
| 한글 | 고양이가 울고 몸을 펴는 모습을 보며 우리말을 만나고, 이어서 익숙한 낱말과 자음·모음을 연결합니다. |
| 영어 | 모모가 그림과 한국어 이름을 먼저 보여 줍니다. 영어 낱말을 듣고, 나이에 따라 그림 찾기와 첫 글자, 짧은 주문으로 이어집니다. |
| 숫자 | 사물을 눌러 한 개씩 옮기며 세고, 나이에 따라 점·숫자 카드와 수량을 연결합니다. |
| 과일 가게 | 과일을 모모에게 건네고, 바구니에 담고, 진열합니다. 한 번 누르거나 목표 가까이에 끌어 놓을 수 있습니다. |
| 빵집 | 반죽을 누르고, 쿠키 모양을 찍고, 쟁반을 채웁니다. |

세 과목에서는 상단의 **카드**와 **따라 그리기**를 필요할 때 펼칠 수 있습니다. 나이를 바꾸면 새 연령의 놀이를 열고, 이전 연령으로 돌아오면 그 자리를 이어갑니다. rc6과 이전 진행 중 주문은 보호자 메뉴에서 다시 엽니다.

첫 실행은 음성과 효과음이 켜져 있습니다. 소리를 끄면 모모의 몸짓과 그림 단서로 계속 놀 수 있고, 소리 선택은 다음 실행에 반영됩니다.

Godot 4.7.2에서 게임 프로젝트를 가져와 **F5**로 실행합니다. [Godot 프로젝트](godot/project.godot) · [Android 설치와 빌드](docs/ANDROID_RELEASE.md)

## 이전 브라우저 실험판 실행

[프로토타입 ZIP 받기](https://github.com/duafyd/kkoma_learning/archive/refs/heads/development/worksheet.zip). 압축을 풀고 브라우저로 `index.html`을 엽니다. 별도 패키지 설치나 빌드 과정 없이 동작합니다. 로컬 서버에서 확인할 때는 이 디렉터리에서 `python -m http.server 8000`을 실행한 뒤 `http://localhost:8000`을 엽니다.

1. 보호자가 연령을 고르고 아이가 과일 가게나 빵집을 선택합니다.
2. **골고루 놀기**는 한글·영어·수학·관찰·규칙을 하나씩 섞은 다섯 장입니다. 과목을 직접 고르면 세 장입니다.
3. 틀렸을 때 나오는 도움말과 **다시 듣기**를 확인합니다. 만 5세 수학에서는 물건을 담거나 덜어낸 다음 **상자 보내기**를 누릅니다.
4. **새 주문으로 또 놀기**를 눌러 다음 판을 비교합니다. 같은 브라우저에서 최근 문항 조합을 기억합니다. 한국어·영어 발음은 기기에서 제공하는 음성을 사용합니다.

## 이어서 작업하기

작업 브랜치는 `development/worksheet`입니다. 새 채팅에서는 **“duafyd/kkoma_learning의 development/worksheet 브랜치에서 docs/HANDOFF.md를 읽고 이어서 작업해”**라고 하면 됩니다. [현재 상태와 검토 항목](docs/HANDOFF.md) · [기존 앱 보관 브랜치](https://github.com/duafyd/kkoma_learning/tree/archive/original-app)

## 갤럭시탭 에셋 시안

[모모와 가게 · 에셋 한눈에 보기](docs/preview/momo.jpg) · [움직임과 효과음 · 8초 MP4](docs/preview/momo.mp4). 캐릭터와 색감을 먼저 검토하기 위한 시안입니다.
