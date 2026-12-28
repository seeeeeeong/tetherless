# Tetherless

[English](README.md) | **한국어**

[![ci](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml/badge.svg)](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/seeeeeeong/tetherless)](https://github.com/seeeeeeong/tetherless/releases)
[![license](https://img.shields.io/github/license/seeeeeeong/tetherless)](LICENSE)

**테더링 한도 말고, 폰 데이터로 노트북 인터넷을 씁니다.**

폰 데이터는 넉넉한데 테더링 한도는 적은 요금제가 많습니다. Tetherless를 쓰면 노트북 인터넷이 안드로이드 폰에 깔린 앱을 거쳐 나갑니다. 그래서 폰에는 테더링이 아니라 앱이 쓴 데이터로 기록됩니다. 루팅은 필요 없습니다.

<p align="center">
  <img src="docs/images/demo.gif" width="760" alt="폰에서 Tetherless 앱을 열면 맥 메뉴바 화면이 '폰 앱이 열려 있지 않음'에서 '폰 데이터 사용 중'으로 바뀌고 사용량이 올라간다.">
  <br>
  <sub>폰에서 앱을 열면 맥이 알아서 바뀝니다. 실제 앱 화면을 이어 붙인 그림이고, 연결 장면을 녹화한 것은 아닙니다.</sub>
</p>

## 이럴 때 씁니다

- 데이터는 넉넉한데 테더링(공유 데이터) 한도 때문에 노트북을 마음껏 못 쓸 때
- 테더링 한도를 다 써서 노트북 인터넷이 느려지거나 끊겼을 때
- 브라우저만이 아니라 터미널, 게임, 화상회의까지 폰 데이터로 쓰고 싶을 때

## 특징

- 처음 한 번만 설정하면, 다음부터는 앱을 열고 핫스팟에 연결하기만 하면 됩니다.
- 노트북 인터넷이 전부 폰 앱을 거칩니다. 프로그램마다 따로 설정하지 않아도 됩니다.
- 쓰다가 앱이 멈추면 인터넷을 막고 알려 줍니다. 모르는 사이에 테더링 한도를 쓰는 일이 없습니다.
- 광고와 회원가입이 없고, 중간에 거치는 서버도 없습니다.

## 쓰기 전에

- 요금이 어떻게 계산되는지는 통신사에 달려 있습니다. 처음에는 조금만 써 보고, 통신사 앱에서 어느 데이터가 줄었는지 확인하세요.
- 통신사 약관에 어긋날 수 있습니다.
- 폰은 안드로이드 12 이상이어야 합니다. 아이폰은 안 됩니다.

## 설치

1. **폰에 앱을 설치합니다.** [최신 버전](https://github.com/seeeeeeong/tetherless/releases/latest)에서 `.apk` 파일을 받아 엽니다. 출처를 알 수 없는 앱이라고 물으면 설치를 허용하세요. 앱을 열어 핫스팟을 켜고, 알림과 배터리 최적화 제외를 물으면 허용합니다.

2. **컴퓨터에 설치합니다.**

   맥은 터미널에 붙여 넣습니다. [Homebrew](https://brew.sh/ko/)가 없으면 먼저 설치하세요.

   ```bash
   brew install seeeeeeong/tap/tetherless
   ```

   윈도우(베타)는 PowerShell에 붙여 넣습니다.

   ```powershell
   irm https://github.com/seeeeeeong/tetherless/releases/latest/download/install.ps1 | iex
   ```

3. **컴퓨터를 폰 핫스팟에 연결하고, 한 번만 실행합니다.** 이때 컴퓨터 암호나 지문, 권한 허용을 물어봅니다.

   ```bash
   tetherless auto
   ```

이제부터는 폰에서 앱을 열고 핫스팟에 연결하면 됩니다. 맥 메뉴바 아이콘을 눌러 "Using your phone's data"라고 나오면 폰 데이터를 쓰는 중입니다.

## 인터넷이 안 될 때

```bash
tetherless doctor
```

핫스팟, 폰 앱, 모바일 데이터, 연결 상태를 차례로 확인하고, 문제가 있으면 고치는 방법을 알려 줍니다. 설명은 영어로 나옵니다.

## 끄기, 업데이트, 삭제

| 하려는 일 | 명령 |
| --- | --- |
| 잠깐 끄기, 다시 켜기 | `tetherless pause`, `tetherless resume` |
| 맥에서 업데이트 | `brew upgrade tetherless` 다음에 `tetherless auto` |
| 맥에서 삭제 | `tetherless manual` 다음에 `brew uninstall tetherless` |

잠깐 끄고 켜는 것은 메뉴바 화면의 스위치로도 됩니다. 메뉴바 아이콘은 macOS 14부터 나옵니다.

## 윈도우 (베타)

윈도우 10(1809) 이상에서 씁니다. 시험용 컴퓨터에서는 확인했지만, 실제 노트북에서 써 본 사람은 아직 없습니다. 써 보셨다면 되는지 안 되는지 [이 글](https://github.com/seeeeeeong/tetherless/issues/26)에 댓글로 남겨 주세요. 한국어로 쓰셔도 됩니다. 업데이트와 삭제 방법, 안 되는 경우는 [영어 설명서](README.md#windows-beta)에 있습니다.

## 자주 묻는 질문

**정말 테더링으로 안 잡히나요?** 안드로이드에는 앱이 쓴 데이터로 기록됩니다. 통신사가 어떻게 계산하는지는 통신사마다 다를 수 있어서, 조금 써 보고 사용량을 확인하는 것이 가장 정확합니다.

**속도는 얼마나 나오나요?** 한국 5G에서 파일 네 개를 동시에 받았을 때 116~334Mbps가 나왔습니다. 신호에 따라 많이 달라집니다. [측정 기록(영어)](docs/how-it-works.md#measurements)

**태블릿이나 게임기도 되나요?** 아니요, 컴퓨터만 됩니다. 다른 기기까지 연결하려면 [Shizzi](https://github.com/carlelieser/shizzi)를 보세요.

**다른 사람이 제 폰 데이터를 쓸 수 있나요?** 폰 핫스팟에 연결된 기기만 쓸 수 있습니다. 앱에 따로 비밀번호는 없습니다.

## 더 보기

[다른 앱과 비교](README.md#how-it-compares), [리눅스에서 쓰기](README.md#linux-experimental), [작동 원리](docs/how-it-works.md)는 영어로 되어 있습니다.

## 같은 개발자의 다른 앱

[skiff](https://github.com/seeeeeeong/skiff)는 맥과 폰 브라우저 사이에서 파일과 글을 주고받는 앱이고, [Tender](https://github.com/seeeeeeong/tender)는 안드로이드 폰을 맥의 보조 화면으로 쓰는 앱입니다. 설명은 영어로 되어 있습니다.

## 라이선스

[Apache 2.0](LICENSE)
