# 1.1-rc1 구현과 확인 기록

2026-12-09 · 개발 브랜치 `development/worksheet` · Android 버전 코드 15.

## 설치해서 달라지는 부분

홈의 다섯 메뉴는 모두 새 학습지로 들어간다. 먼저 대상 그림과 이름을 보고, 아이가 ‘같이 해 보자’를 눌러 직접 해 본다. 소리가 끝났다고 다음 장으로 넘어가지 않는다. ‘공’은 누르면 굴러갔다 돌아오고 같은 이름 카드로 반복한다. 수 주문은 원하는 만큼 담거나 꺼낸 뒤 직접 건넨다. 글자 조합은 필요한 조각을 순서대로 붙인다. 분류와 반복 무늬, 두 바구니에 서로 다른 수를 담는 장도 있다.

한글의 자모 24자·음절 19개·낱말 7개와 생활 그림, 영어 대소문자 26쌍, 숫자 0~20을 카드와 쓰기로 연다. 숫자 카드에는 실제 개수의 사과와 점, 큰 숫자를 나란히 두고 하나씩 짚어 셀 수 있다. 0에는 빈자리를 보여 준다. 쓰기에는 옛판의 획 순서와 큰 시작점을 쓰고 도움받아 한 획씩 완성할 수 있다.

| 실행 항목 | 구현 파일 |
| --- | --- |
| 20개 연령·메뉴 경로와 60단원 | `godot/workbook.json` |
| 소개·반복·찾기·조합·수량 증감·비교·분류·두 주문·무늬 | `godot/workbook_page.gd` |
| 독립 카드·글자·쓰기 진입, 이전과 다른 보기 위치, 완료 중복 방지 | `godot/round.gd` |
| 옛판에서 옮긴 129종 획 경로와 큰 길 따라쓰기 | `godot/workbook_paths.json`, `godot/trace_two.gd` |
| 보고 만난 것과 소리를 끝까지 들은 것, 직접 한 것과 그림 도움의 구분 | `workbook_page.gd`의 상태와 노출 신호, `round.gd`의 기록 |
| 현재 수량·글자 조각·분류 위치·첫 소개 위치의 이어하기 | `workbook1_<age>_<menu>` 저장 영역 |
| 관찰한 행동을 보여 주는 보호자 기록 | `godot/profile.gd` |

## 자산과 재생성

그림 카드는 옛 Flutter판의 이모지 소재를 PNG로 옮겼다. 모모·가게·배경은 현행 미술이다. 이모지 출처와 Jua 글꼴 라이선스는 `godot/art/workbook/EMOJI-LICENSE.txt`와 `OFL.txt`에 있다. 임시 A 계열의 오프라인 합성음 241개를 새 대사 키로 넣었다. 낱말·글자 이름·수 세는 말을 개별 클립으로 다룬다.

`python tools/build_workbook.py`는 원본 커밋 `690dbb8`에서 카드와 획을 읽고 새 단원 원고를 합친다. 얕은 체크아웃에 원본이 없으면 `git fetch origin archive/original-app`로 가져온다. 그림 생성에는 Pillow와 Noto Color Emoji가 필요하다. 음성을 다시 만들 때는 Supertonic 3의 helper 모듈을 Python 경로에 두고 `python tools/render_workbook_audio.py <Supertonic 폴더>`를 실행한다. 폴더 안에는 `model/onnx`와 `model/voice_styles/F1.json`이 있어야 한다.

## 확인 범위

- 소스의 새 단원 검사에서 네 연령 × 다섯 메뉴 × 세 단원, 카드 서가, 글자 서가, 쓰기 경로를 확인했다. 소개만 보고 완료되지 않는 것, 틀린 선택 후 계속할 수 있는 것, 직접 수량 증감, 두 주문의 수량, 완료 기록 중복 방지, 수량 복원, 메뉴 사이 음소거 유지가 통과했다.
- 기존 가게 탭·놓기, 독립 과목 경로, 라운드 흐름, rc6 카탈로그 128개 회귀 검사에서 실패 0건이었다.
- 새 음성 241개를 실제 WAV로 열고, 129종 경로의 좌표·획을 검사했다. APK 안의 단원 데이터가 소스와 일치하는지도 비교했다. APK에서 게임 리소스를 추출해 실행한 60단원·서가 검사에서 실패 0건이었다.
- 960×600 데스크톱 렌더링에서 공 낱말 카드·자모 조합·수량 주문을 열어 보았다. 상단 카드 탐색이 다시 듣기·소리 버튼과 겹치던 위치를 고쳤다.
- Android 8.1 API 27, x86_64 에뮬레이터의 960×600 가로 화면에서 이전 기록이 있는 설치본 위로 새 패키지를 설치했다. 연령 선택, 만 2세 한글 ‘공’의 소개·반복, 쉬기에서 홈으로 복귀, 숫자 ‘하나’의 소개·담기·직접 건네기·완료를 실제 터치로 확인했다. 저장 파일에서도 소개 이력과 수량 1, 단원 완료를 확인했다. [안드로이드 한글](../preview/workbook-android-hangul.png) · [안드로이드 숫자 완료](../preview/workbook-android-number.png)
- 에뮬레이터의 SwiftShader에서 GL 셰이더 한도 오류가 나 호스트 Mesa 그래픽으로 다시 부팅했다. Android System UI가 ANR을 일으켜 테스트 동안 해당 서비스를 비활성화하고 zygote를 재시작했다. 이후 만 2세 영어 ball의 소개·직접 반복도 눌러 보았다. 이 앱 세션의 Godot·AndroidRuntime 오류 로그는 비어 있었다. [안드로이드 영어](../preview/workbook-android-english.png) 검수가 끝난 뒤 System UI를 다시 활성화했다. 이 환경의 해결 과정은 실제 Galaxy Tab 검증과 구분한다.

실제 Galaxy Tab에서의 손가락 조작과 스피커, 만 2·3·4·5세 아이의 이해·재미·반복 의사는 사용자 관찰이 필요하다. 자동 완료·조작 검사만으로 학습 효과를 판정하지 않는다. 같은 목표를 다른 그림으로 다시 만나는 분량과 연출의 체감은 아이가 사용한 뒤 계속 편집한다.

## 다음 채팅의 진입점

[인수인계](../HANDOFF.md)에서 실행본을 확인하고, [전체 단원표](UNITS.md)와 이 파일의 관찰 기록을 함께 읽는다. 피드백이 들어오면 단원 ID, 누른 대상, 기대한 변화와 실제 변화를 적고 해당 원고·화면·소리를 함께 수정한다.

## 설치 파일

[Galaxy Tab arm64 설치본](https://raw.githubusercontent.com/duafyd/kkoma_learning/development/worksheet/trial/momo-workbook-arm64.apk) · [공 낱말 카드](../preview/workbook-word.jpg) · [자모 조합](../preview/workbook-compose.jpg) · [수량 주문](../preview/workbook-number.jpg)

파일 SHA-256은 `d290638ac6fc6bbd81eb7e4dbd38cda76b1ccec1fd727659671d568f72c56616`이다. GitHub 커밋 64dae53의 파일을 다시 내려받아 로컬 APK와 바이트 단위로 비교했다. 기존 직접 설치판과 같은 테스트 인증서로 서명했고, 앱 ID도 같다. 스토어 공개용 업로드 인증서와 AAB는 기존 배포 절차에서 별도로 다룬다.

회귀 명령은 `godot --headless --path godot --script res://tests/lesson_flow.gd`와 `res://tests/workbook_input.gd`다. 기존 `round_flow.gd`, `catalog_flow.gd`, `subject_routes.gd`, `tap_flow.gd`도 실행한다. 테스트 마지막에는 오디오를 멈추고 서버가 정리될 시간을 둔다.
