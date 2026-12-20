# KTX 열차 와이파이 (KTX-WiFi-Free) 포털 조사

2026-12-20, 포항행 KTX 차내에서 `KTX-WiFi-Free`에 연결해 [freepass-wifi-survey](https://github.com/freepass-wifi/freepass-wifi-survey)의 수집기(macOS 27.3, Apple 실리콘)로 세 번 조사했다. 수집기는 GET만 보내고 폼을 제출하지 않았다. 세 번째 실행에서는 포털 페이지가 보여 주는 같은 호스트의 그림을 저장해 안내 문구를 읽었다. 기기 값(MAC, IP, 세션)은 적지 않는다.

## 결론

- **동의 문구가 있다. 다만 링크가 아니라 그림 속 글자다.** 첫 화면의 안내 그림(`mobile22_kor.png`)이 개인정보 수집·이용을 고지하고, "접속하기" 버튼을 누르면 동의한 것으로 처리한다고 적는다. 내용은 [동의 문구](#동의-문구)에 있다. 별도의 약관 페이지나 링크는 없다.
- 이 프로젝트의 규칙은 "약관 링크를 확인한 포털만 지원 목록에 올린다"이다. 링크 대신 그림으로 고지하는 포털을 그 규칙에 맞는 것으로 볼지는 사용자가 정할 일이다. **그 결정 전까지 지원 대상이 아니다.**
- 인증은 버튼 한 번이다. 폼의 `UserName`과 `Password`가 둘 다 기기 MAC으로 미리 채워져 있고, 안내 그림을 누르면 `document.form1.submit()`으로 같은 주소에 POST한다. 사용자가 입력하는 값은 없다.
- 안내는 `KTX-WiFi-Secure`(WPA2-Enterprise, PEAP) 이용을 권한다. 그 공용 계정 값은 포털 그림에 공개되어 있지만 이 문서에는 옮기지 않는다. `KTX-WiFi-Secure`는 포털이 아니라 802.1X라 이 도구의 대상이 아니다.

## 확인된 것과 아닌 것

| | |
|---|---|
| 확인됨 | 탐지 요청의 302와 리디렉션 주소 형식, 안내 페이지 HTML과 폼, `wifi7.php`(이용 안내), 안내 그림의 문구 |
| 확인 못 함 | 폼 POST의 응답과 성공 판정, 인증 뒤 탐지 요청의 응답, 세션 유지 시간(그림은 "접속 24시간 후 정보 삭제"라고만 적는다), 열차·편성마다 포털 서버가 같은지, 다른 OS(Windows)에서의 탐지 요청 결과 |
| 가설 | 게이트웨이가 CoovaChilli 계열의 UAM 구조라는 것(`uamip`, `uamport`, `challenge`, `res=notyet`에서 읽은 추정). 서버 헤더는 `AnyLink`다 |

## 흐름

1. 탐지 요청 세 개(`captive.apple.com`, `msftconnecttest.com`, `connectivitycheck.gstatic.com`)가 모두 `HTTP/1.0 302`로 같은 주소에 리디렉션된다. 세 번의 조사 모두 같았다.
2. 리디렉션 대상은 공인 IP 주소의 `/anylink4.cgi?res=notyet&…`다. 응답 본문의 HTML 주석에 WISPr XML(`WISPAccessGatewayParam`)이 있고, 그 안에 `res=smartclient` 로그인 주소와 게이트웨이의 `/abort` 주소가 있다. 브라우저가 아닌 클라이언트용 자동 로그인 경로로 보인다. 확인하지 않았다.
3. 안내 페이지(`anylink4.cgi`, 200, chunked)는 `doOnLoad(4, …)`로 시작한다. `result`가 1이면 원래 주소로 보내는 코드가 있어, 인증 뒤 같은 페이지가 성공 결과를 내는 것으로 보인다. 확인하지 않았다.
4. 페이지의 폼 `form1`은 `method=post`, `action=""`(현재 주소)이다. 필드 순서: `challenge`, `uamip`, `uamport`, `userurl`, `ssid`, `UserName`, `Password`, `button`, `nasid`. 모두 hidden이고 값은 서버가 채운다.
5. 언어별(`ko`, `en`) 안내 그림 중 하나를 누르면 폼이 제출된다. 그 아래 그림 링크 `wifi7.php?lang=<mkr|men>&size=100`은 그림 한 장(`info_mkr.png`, `info_men.png`)만 있는 보안 접속 안내다.

## 요청 순서

| 순서 | 요청 | 비고 |
|---|---|---|
| 1 | `GET captive.apple.com/hotspot-detect.html` | 302 |
| 2 | `GET <portal>/anylink4.cgi?res=notyet&…` | 200, 안내 페이지와 폼 |
| 3 | `POST <portal>/anylink4.cgi?res=notyet&…` (같은 주소) | 수집기는 보내지 않았다. 응답 미확인 |

## 동의 문구

`mobile22_kor.png`의 문구를 요약한다(원문은 그림).

- KORAIL WiFi 서비스 사용을 위해 단말 정보를 수집·이용한다.
- 목적: KORAIL WiFi 접속 인증. 항목: 단말 MAC 주소. 보유 기간: 접속 24시간 후 삭제.
- 접속하기 버튼을 누르면 위 개인정보 이용에 동의한 것으로 처리된다.
- 암호화되지 않은 개방형 네트워크이며 민감한 서비스 이용을 자제하라는 경고가 이어진다.

첫 화면 그림(`mobile21_kor.png`)의 버튼 문구는 "보안 안내 확인 후 KORAIL WiFi NON SECURE 접속하기"다.

## 마스킹 키

리디렉션과 폼 주소의 쿼리 키: `res`, `uamip`, `uamport`, `challenge`, `userurl`, `nasid`, `mac`, `apmac`, `ssid`, `vlan`, `sg`. 이 중 `mac`, `apmac`, `nasid`, `challenge`, `sg`는 기기·장비·세션 값이다. 키가 확정되기 전까지는 모든 값을 마스킹한다는 규칙을 그대로 따른다. 폼의 `UserName`, `Password`는 기기 MAC이므로 로그에 남기지 않는다.

## 이식할 경우 정할 것

- SSID 목록(`KTX-WiFi-Free`. 다른 노선이나 SRT는 미조사).
- POST 대상 호스트 검증: 포털 주소가 공인 IP 하나로만 보였다. 이름이 없으므로 리디렉션이 가리킨 주소와 같은지로 검증해야 한다.
- 성공 판정: 인증 뒤 탐지 요청이 가로채이지 않는지로 볼지, `anylink4.cgi`의 `res=success` 같은 응답으로 볼지. HAR로 확인이 필요하다.
