# Tetherless

[English](README.md) | **한국어**

[![ci](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml/badge.svg)](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/seeeeeeong/tetherless)](https://github.com/seeeeeeong/tetherless/releases)
[![license](https://img.shields.io/github/license/seeeeeeong/tetherless)](LICENSE)

핫스팟 쓸 때 테더링 한도 대신 폰 데이터를 쓰는 앱입니다. 한도가 부족해서 만들었습니다.

휴대폰이 프록시 역할을 하고, 노트북 트래픽을 휴대폰으로 보내 테더링이 아닌 '데이터'로 나가게 합니다. 루팅은 필요 없습니다.

<p align="center">
  <img src="docs/images/demo.gif" width="760" alt="폰에서 Tetherless 앱을 열면 맥 메뉴바 화면이 '폰 앱이 열려 있지 않음'에서 '폰 데이터 사용 중'으로 바뀌고 사용량이 올라간다.">
  <br>
  <sub>실제 앱 화면을 이어 붙인 그림입니다. (녹화 아님)</sub>
</p>

## 동작 방식

```
PC sing-box(TUN) -> 핫스팟 -> 휴대폰 앱(SOCKS5 프록시) -> 모바일 데이터
```

PC 트래픽을 전부 휴대폰으로 보냅니다. 브라우저 말고 터미널에서 쓰는 git이나 게임도 됩니다. 중간에 거치는 서버는 없습니다.

쓰다가 앱이 꺼지면 PC 인터넷도 끊깁니다. 모르고 테더링 한도를 쓰게 될까 봐 일부러 막았습니다. 앱을 다시 켜면 돌아옵니다.

자세한 구조와 만들면서 막혔던 부분은 [여기](docs/how-it-works.md)에 정리했습니다. (영어)

## 지원 환경

- 안드로이드 12 이상 (아이폰은 안 됩니다)
- 맥
- 윈도우 10(1809) 이상, 베타
- 리눅스는 실험 단계입니다. [영어 문서](README.md#linux-experimental)를 참고해 주세요.

## 설치

1. [Releases](https://github.com/seeeeeeong/tetherless/releases/latest)에서 apk를 받아 휴대폰에 설치합니다. 앱을 열고 핫스팟을 켭니다. 알림과 배터리 최적화 제외를 물어보면 허용해 주세요.

2. PC에 설치합니다.

   맥 ([Homebrew](https://brew.sh/ko/) 필요)

   ```bash
   brew install seeeeeeong/tap/tetherless
   ```

   윈도우 (PowerShell)

   ```powershell
   irm https://github.com/seeeeeeong/tetherless/releases/latest/download/install.ps1 | iex
   ```

3. PC를 휴대폰 핫스팟에 연결하고 실행합니다. 처음 한 번만 하면 되고, 이때 PC 비밀번호나 권한을 물어봅니다.

   ```bash
   tetherless auto
   ```

다음부터는 앱을 켜고 핫스팟에 연결하면 됩니다. 맥 메뉴바 아이콘을 눌러서 `Using your phone's data`라고 나오면 잘 된 겁니다. (macOS 14 이상)

## 명령어

```bash
tetherless doctor   # 인터넷이 안 될 때 원인 찾기 (영어로 나옵니다)
tetherless pause    # 잠깐 끄기
tetherless resume   # 다시 켜기
```

맥에서 업데이트하거나 지울 때는 이렇게 합니다. 윈도우는 [영어 문서](README.md#windows-beta)에 있습니다.

```bash
# 업데이트
brew upgrade tetherless
tetherless auto

# 삭제
tetherless manual
brew uninstall tetherless
```

## 주의 사항

- 통신사 약관에 어긋날 수 있습니다. 사용량을 어떻게 계산하는지도 통신사마다 다를 수 있으니, 처음엔 조금만 써보고 확인해 주세요.
- 앱을 안 켜고 핫스팟에 연결하면 그냥 테더링입니다.
- 프록시에 비밀번호는 없고, 핫스팟에 연결된 기기만 쓸 수 있습니다.
- IPv4만 됩니다.
- 윈도우는 GitHub 서버에서만 테스트했고 실제 노트북에서는 아직 못 써봤습니다. 써보신 분은 [여기](https://github.com/seeeeeeong/tetherless/issues/26)에 댓글 남겨 주시면 감사하겠습니다.

## 기타

- 속도는 갤럭시 Z 폴드8, 5G에서 파일 4개를 동시에 받을 때 116~334Mbps 나왔습니다. 신호에 따라 많이 달라집니다.
- 태블릿이나 게임기는 안 됩니다. 필요하시면 [Shizzi](https://github.com/carlelieser/shizzi)를 써보세요.

## 라이선스

[Apache 2.0](LICENSE)
