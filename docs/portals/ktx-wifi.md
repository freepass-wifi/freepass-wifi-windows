# KTX 열차 와이파이 (KTX-WiFi-Free) 포털 조사

2026-12-20, 포항행 KTX 차내에서 `KTX-WiFi-Free`에 연결해 [freepass-wifi-survey](https://github.com/freepass-wifi/freepass-wifi-survey)의 수집기(macOS 27.3, Apple 실리콘)로 세 번 조사했다. 수집기는 GET만 보내고 폼을 제출하지 않았다. 세 번째 실행에서는 포털 페이지가 보여 주는 같은 호스트의 그림을 저장해 안내 문구를 읽었다. 이어서 사용자가 동의 문구를 읽고 브라우저(Brave, Chromium 계열)에서 직접 버튼을 눌러 접속했고, 그 네트워크 기록(HAR)을 수집기의 `har` 명령으로 마스킹해 [인증 흐름](#인증-흐름-har)을 확인했다. 기기 값(MAC, IP, 세션)은 적지 않는다.

## 결론

- **동의 문구가 있다. 다만 링크가 아니라 그림 속 글자다.** 첫 화면의 안내 그림(`mobile22_kor.png`)이 개인정보 수집·이용을 고지하고, "접속하기" 버튼을 누르면 동의한 것으로 처리한다고 적는다. 내용은 [동의 문구](#동의-문구)에 있다. 별도의 약관 페이지나 링크는 없다.
- 이 프로젝트의 규칙은 "약관 링크를 확인한 포털만 지원 목록에 올린다"이다. 링크 대신 그림으로 고지하는 포털을 그 규칙에 맞는 것으로 볼지는 사용자가 정할 일이다. **그 결정 전까지 지원 대상이 아니다.**
- 인증은 버튼 한 번이다. 폼의 `UserName`과 `Password`가 둘 다 기기 MAC으로 미리 채워져 있고, 안내 그림을 누르면 `document.form1.submit()`으로 같은 주소에 POST한다. 사용자가 입력하는 값은 없다.
- 성공하면 포털이 브라우저를 게이트웨이의 `:10000/logon`으로 보내고, 게이트웨이가 `anylink4.cgi?res=success&…&timeleft=7200`으로 302한다. 성공 페이지 제목은 "Logged in to Wi-Fi Network"이고, 같은 브라우저의 `captive.apple.com` 탭은 "Success"를 보였다. 세션은 2시간(7200초)으로 보인다.
- 안내는 `KTX-WiFi-Secure`(WPA2-Enterprise, PEAP) 이용을 권한다. 그 공용 계정 값은 포털 그림에 공개되어 있지만 이 문서에는 옮기지 않는다. `KTX-WiFi-Secure`는 포털이 아니라 802.1X라 이 도구의 대상이 아니다.

## 확인된 것과 아닌 것

| | |
|---|---|
| 확인됨 | 탐지 요청의 302와 리디렉션 주소 형식, 안내 페이지 HTML과 폼, `wifi7.php`(이용 안내), 안내 그림의 문구, 폼 POST부터 `res=success`까지의 요청 순서와 상태 코드(HAR), 인증 뒤 `captive.apple.com`이 "Success"를 돌려준 것(브라우저 화면) |
| 확인 못 함 | POST 200 응답 본문(1331바이트)이 `/logon`으로 보내는 방식(meta refresh인지 스크립트인지), `/logon`의 `password`가 MAC 그대로인지 `challenge`로 계산한 값인지(마스킹된 요약이라 보이지 않는다), 첫 POST 세 번과 네 번째 POST(302)가 실패한 원인, 세션이 끝난 뒤의 동작, 열차·편성마다 포털 서버가 같은지, Windows에서의 탐지 요청 결과 |
| 가설 | 게이트웨이가 CoovaChilli 계열의 UAM 구조이고, `anylink4.cgi`가 `challenge`와 비밀값으로 `/logon`의 `password`를 계산해 내려준다는 것(CoovaChilli의 일반적인 UAM 흐름과 요청 모양이 같다). 서버 헤더는 `AnyLink`다 |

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
| 3 | `POST <portal>/anylink4.cgi?res=notyet&…` (같은 주소) | 200, 1331바이트. 아래 HAR 참고 |
| 4 | `GET <uamip>:10000/logon?username=…&password=…&userurl=…` | 302 |
| 5 | `GET <portal>/anylink4.cgi?res=success&uamip=…&uamport=…&uid=…&timeleft=…&userurl=…&nasid=…&redirurl=…&mac=…&apmac=…&ssid=…&vlan=…&sg=…` | 200, "Logged in to Wi-Fi Network" |

## 인증 흐름 (HAR)

2026-12-21, 브라우저 기록 29건 중 문서·스크립트 16건. 그림과 CSS는 수집기가 뺐다.

| # | 요청 | 결과 | 비고 |
|---|---|---|---|
| 1–2 | `GET http://<portal>/anylink4.cgi?res=notyet…` | 307 → `https://` 실패 | 브라우저의 HTTPS 자동 전환(`Non-Authoritative-Reason` 헤더). 포털은 HTTPS를 받지 않는다 |
| 3–4 | 같은 주소를 `http://`로, `jquery-latest.min.js` | 200 | 안내 페이지 |
| 5–7 | `POST` 폼 | 상태 0(응답 없음) | 원인 미확인. 열차 안 연결 끊김일 수 있다 |
| 8 | `POST` 폼 | 302 → `res=notyet` 주소 | 인증되지 않고 처음 페이지로 돌아간 것으로 보인다 |
| 9–12 | 안내 페이지 다시 열기 | 307·0·0 뒤 200 | 1–4와 같다 |
| 14 | `POST` 폼 | **200**, 1331바이트 | 필드는 페이지 폼과 같고 `sel_language`가 끝에 붙는다 |
| 15 | `GET <uamip>:10000/logon?username&password&userurl` | **302** → `res=success` | `uamip`는 게이트웨이의 사설 주소, `uamport`는 10000 |
| 16 | `GET <portal>/anylink4.cgi?res=success&…&uid=…&timeleft=…` | 200 | 성공 페이지. 이 기록에서는 `uid`가 기기 MAC과 같은 값이었다 |

- 성공 페이지는 다른 포털 주소(같은 대역의 공인 IP)에서 왔다. 포털 주소는 최소 두 개다.
- POST의 `Content-Type`은 `application/x-www-form-urlencoded`이다. 요청에 쿠키는 없고 응답도 쿠키를 주지 않는다.
- 폼 POST에는 브라우저가 붙이는 `sel_language` 필드가 하나 더 있다. 페이지 폼의 `<select>` 값이다.

## 동의 문구

`mobile22_kor.png`의 문구를 요약한다(원문은 그림).

- KORAIL WiFi 서비스 사용을 위해 단말 정보를 수집·이용한다.
- 목적: KORAIL WiFi 접속 인증. 항목: 단말 MAC 주소. 보유 기간: 접속 24시간 후 삭제.
- 접속하기 버튼을 누르면 위 개인정보 이용에 동의한 것으로 처리된다.
- 암호화되지 않은 개방형 네트워크이며 민감한 서비스 이용을 자제하라는 경고가 이어진다.

첫 화면 그림(`mobile21_kor.png`)의 버튼 문구는 "보안 안내 확인 후 KORAIL WiFi NON SECURE 접속하기"다.

## 마스킹 키

리디렉션과 폼 주소의 쿼리 키: `res`, `uamip`, `uamport`, `challenge`, `userurl`, `nasid`, `mac`, `apmac`, `ssid`, `vlan`, `sg`. 이 중 `mac`, `apmac`, `nasid`, `challenge`, `sg`는 기기·장비·세션 값이다. 키가 확정되기 전까지는 모든 값을 마스킹한다는 규칙을 그대로 따른다. 폼의 `UserName`, `Password`는 기기 MAC이므로 로그에 남기지 않는다.

## 다른 열차: Korail-WiFi-Free (ITX-마음)

2026-12-21, ITX-마음(EMU-150, 다원시스 제작) 차내의 `Korail-WiFi-Free`에서 같은 수집기(macOS)로 조사했다. 탐지 요청 세 개가 모두 정상 응답을 받았다(`captive.apple.com` 200, `msftconnecttest.com` 200, `connectivitycheck.gstatic.com` 204). **가로채는 포털이 없고, 연결하면 바로 인터넷이 된다.** 이 도구가 할 일이 없다.

- 장비와 SSID: ITX-마음의 와이파이는 KT(옛 한국통신)에서 임대한 장비이고, 철도 쪽 특수 계약이 적용되어 `Korail-WiFi-Free` SSID를 띄운다(Heon이 열차에서 직접 확인). 같은 KT 장비인 `KT_starbucks`와 달리 동의 포털이 없는 것은 이 계약 때문으로 보인다.

- 이 노트북은 같은 날 다른 열차의 `KTX-WiFi-Free`에서 인증한 적이 있다. SSID와 게이트웨이가 달라 그 인증이 이어졌을 가능성은 낮지만 따로 배제하지는 않았다. macOS의 비공개 Wi-Fi 주소는 SSID마다 달라 MAC도 달랐을 것이다.
- 한 편성, 한 번의 조사다. 다른 ITX-마음 편성이나 다른 차종의 `Korail-WiFi-Free`도 같은지는 모른다.

## 이식할 경우 정할 것

- SSID 목록(`KTX-WiFi-Free`. 다른 노선이나 SRT는 미조사).
- POST 대상 호스트 검증: 포털은 이름 없는 공인 IP이고 최소 두 개다. 리디렉션이 가리킨 주소와 같은지로 검증해야 한다.
- `/logon`으로 가는 단계: POST 200 응답에서 `/logon` 주소를 읽어 따라가야 한다. 응답 본문 형식은 아직 모른다. 게이트웨이 주소(`uamip:uamport`)가 리디렉션 쿼리의 값과 같은지 검증해야 한다.
- 성공 판정 후보: `/logon`의 302가 `res=success`를 가리키는 것, 그리고 그 뒤 탐지 요청이 가로채이지 않는 것. 브라우저 기록에서는 둘 다 성립했다.
- 실패 처리: 이번 기록에서 POST 네 번이 실패했다. 재시도 횟수와 간격을 정해야 한다.
