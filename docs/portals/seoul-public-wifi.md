# 서울시 공공와이파이 (SEOUL) 포털 조사

2026-12-15, 서울의 한 장소에서 `SEOUL` 와이파이에 연결해 [freepass-wifi-survey](https://github.com/freepass-wifi/freepass-wifi-survey)의 수집기로 조사했다. 수집기는 GET만 보내고 폼을 제출하지 않았다. 아래는 그 요약과 포털 스크립트 본문을 읽은 결과이며, 기기 값(MAC, IP, 세션)은 적지 않는다.

## 결론

- **약관이나 개인정보 처리방침 링크, 동의 문구가 없다.** 안내 화면의 문구는 "무료 서비스이며 개인정보와 금융거래는 보안 접속을 권장한다", "자세한 내용은 서울시청 홈페이지에서 확인하시기 바랍니다"뿐이다. 이 프로젝트의 규칙(약관 링크를 확인한 포털만 지원 목록에 올린다)에 따라 **지금은 지원 대상이 아니다.** 동의 절차가 없는 포털을 어떻게 다룰지는 사용자가 정할 일이다.
- 인증은 버튼 한 번이다. "일반 접속"을 누르면 스크립트가 기기 종류(Android, iOS, 그 밖)별로 고정된 공용 게스트 계정을 폼에 넣어 컨트롤러에 POST한다. 사용자별 값은 계정에 없다. 계정 값은 포털이 모든 사용자에게 내려보내는 스크립트에 있다. 이 문서에는 옮기지 않는다.
- 같은 `SEOUL`이라도 장소(AP)에 따라 포털이 둘 이상이다([다른 구조](#같은-ssid의-다른-구조)).
- `SEOUL_Secure`와 `Public WiFi Free`, `Public WiFi Secure`는 이 조사에서 포털을 만나지 못했다.

## 확인된 것과 아닌 것

| | |
|---|---|
| 확인됨 | 아래 흐름의 요청 순서와 응답, 스크립트 본문(`ruckus.js`, `redirect.js`, `citizen.js`), 안내 화면 HTML |
| 확인 못 함 | `redirect.do` POST의 응답, "일반 접속" 뒤 컨트롤러의 응답과 성공 판정, 세션 만료 시간, `citizen_secure.html`의 내용, 이미 인증된 상태에서의 재접속 |
| 가설 | 컨트롤러가 Ruckus SmartZone이라는 것(`scg.ruckuswireless.com`, `SubscriberPortal/hotspotlogin` 경로에서 읽은 추정) |

수집기는 스크립트를 실행하지 않고 POST도 보내지 않아서, POST 응답과 실제 인증 결과는 보지 못했다. 그 부분은 브라우저 HAR로 확인해야 한다.

## 흐름

1. 탐지 요청 세 개(`captive.apple.com`, `msftconnecttest.com`, `connectivitycheck.gstatic.com`)가 모두 같은 주소로 302 리디렉션된다. 이 장소에서는 Microsoft 탐지도 가로채였다. 다른 구조의 장소에서는 Microsoft 탐지만 가로채이지 않았다.
2. 리디렉션 대상은 사설망의 포털 서버 `:10009/redirect/web/redirect/ruckus/index.html`이고, 쿼리에 컨트롤러와 기기 정보가 실린다. 키 이름은 아래 [마스킹 키](#마스킹-키)에 있다.
3. 이 페이지의 스크립트 순서:
   1. `loadAction()`: 폼 `action`을 `http://<nbiIP>:9997/SubscriberPortal/hotspotlogin`으로 채운다. `nbiIP`는 리디렉션 쿼리에서 읽는다. 폼의 `url`, `proxy`, `uip`, `client_mac`도 쿼리 값으로 채운다.
   2. `redirect()`: `POST /redirect/log.do`와 `POST /redirect.do`로 기기 정보(MAC, IP, OS, 브라우저, 언어, 기기 종류)를 JSON으로 보낸다. 응답이 AP 종류와 배너, 팝업을 정한다.
   3. 응답으로 iframe 주소를 정한다: `/redirect/web/main/<pc|mobile>/<citizen|employee|exception_app>.html?lang_code=<ko 등>`. 시민 영역이거나 AP가 등록되지 않았으면 `citizen.html`이다.
4. 안내 화면 `citizen.html`에는 "일반 접속"과 "보안 접속" 버튼이 있다. 일반 접속은 `formSubmit()` → 부모의 `submitForm()` → `submitAction(id, password)`로 폼을 제출한다. 보안 접속은 `citizen_secure.html`로 이동한다.
5. 폼 제출은 `POST http://<nbiIP>:9997/SubscriberPortal/hotspotlogin`이다. 필드는 `username`, `password`, `url`(원래 가려던 주소), `proxy`, `uip`, `client_mac`이다.

## 요청 순서

수집기가 본 순서다. `/redirect/log.do`와 `/redirect.do`는 스크립트가 보내서 수집기에는 보이지 않는다.

| 순서 | 요청 | 비고 |
|---|---|---|
| 1 | `GET captive.apple.com/hotspot-detect.html` | 302 |
| 2 | `GET <portal>:10009/redirect/web/redirect/ruckus/index.html?…` | 200, 스크립트 목록 포함 |
| 3 | 같은 호스트의 스크립트 | `ruckus.js`, `redirect.js`, `jquery_module.js` 등 |
| 4 | `GET …/redirect/web/main/pc/citizen.html?lang_code=ko` | 스크립트가 조립하는 주소라 수집기가 `--get`으로 직접 지정해야 한다 |
| 5 | `GET …/redirect/js/citizen.js`, `localizationHandler.js` | 안내 화면의 스크립트 |

응답 헤더 순서 등 바이트 수준 기록은 하지 않았다. 브라우저 HAR이 필요하다.

## 마스킹 키

리디렉션 쿼리와 폼에서 기기를 식별하는 값의 키 이름이다. 새 포털의 마스킹 목록이 확정되기 전에는 쿼리 값을 모두 가린다.

| 위치 | 키 |
|---|---|
| 리디렉션 쿼리 | `client_mac`, `mac`(AP), `uip`, `apip`, `nbiIP`, `sip`, `zoneName`, `StartURL`, `url`(원래 주소), 그 밖에 `domain_name`, `reason`, `wlanName`, `dn`, `ssid`, `proxy`, `vlan`, `wlan`, `sshTunnelStatus` |
| 폼 `login` | `uip`, `client_mac`, `url`, `username`, `password` |
| `redirect.do` 본문(JSON) | `user_mac_address`, `user_ip_address`, `ap_mac_address`, `member_id` |

`nbiIP`, `sip`, `apip`는 인프라 주소다. `uip`와 `client_mac`은 기기 값이다.

## 포트를 만든다면 알아야 할 것

- **POST 대상 호스트가 리디렉션 쿼리에서 온다.** 컨트롤러 주소 `nbiIP`가 URL 쿼리에 실려 오므로, 조작된 리디렉션이 다른 호스트로 POST를 보내게 만들 수 있다. 이 도구의 규칙("데이터는 지정된 주소 아래로만 POST")과 맞지 않아서, 포트를 만들려면 호스트를 사설 주소 대역으로 검증하는 규칙부터 정해야 한다.
- 공용 게스트 계정을 사용자 대신 넣는 것은 포털 자신의 스크립트가 하는 일을 그대로 되풀이하는 것이다. 다만 약관이 없다는 점은 위 결론과 같다.
- 인증 뒤 인터넷이 열렸는지 판정하는 기준을 아직 모른다.
- 기기 종류를 `navigator.userAgent`로 정해 계정을 고른다. 요청을 브라우저와 맞추려면 이 값도 맞아야 할 수 있다.

## 같은 SSID의 다른 구조

같은 `SEOUL`이라도 이 문서의 구조(Ruckus 컨트롤러)와 다른 구조를 한 번 만났다. 다른 장소에서 포털이 `radius.netlive.kr`로 리디렉션되었고, 페이지에 자동 제출되는 폼이 `http://<ip>/www/coova.html`로 POST하는 구조(CoovaChilli 계열로 보이나 추정)였다. 약관 링크는 그쪽에서도 찾지 못했다. 자세히 조사하지 않았다. 장소별로 어떤 구조인지는 더 모아야 한다.

## 다음 조사

1. `SEOUL`에서 개발자 도구 Network를 켜고 "일반 접속"을 한 번 눌러 HAR를 저장한다(약관이 없다는 것을 알고 누르는 것). 요청 헤더 순서, `hotspotlogin`의 응답, 성공 판정, 인터넷 개통을 본다.
2. `citizen_secure.html`을 수집한다(`--get "/redirect/web/main/pc/citizen_secure.html?lang_code=ko"`). 보안 접속에 약관이 있는지 본다.
3. 인증된 상태로 재접속했을 때와 세션이 만료됐을 때의 응답을 본다.
4. 장소별로 구조가 어떻게 다른지, `SEOUL_Secure`와 `Public WiFi Free`/`Secure`의 포털을 다른 장소에서 다시 조사한다. 장소와 시각을 함께 적는다.
