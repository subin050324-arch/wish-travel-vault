# WishTravelVault (가고 싶은 여행지 보관함)

Flutter Web 기반 공공데이터 관광지 조회 및 개인 보관함 웹 애플리케이션입니다. ([기말] Flutter 기반 공공데이터 웹앱 개발 해커톤 제출물)

- 배포 링크: https://subin050324-arch.github.io/wish-travel-vault/
- 저장소: https://github.com/subin050324-arch/wish-travel-vault
- 채점용 테스트 계정: `kmoonki@hywoman.ac.kr` / `123456` (이름: `홍길동`)

## 1. 프로젝트 주제 및 기획 의도
- 선정 Open API: **한국관광공사_국문 관광정보 서비스_GW** (`KorService2` / `areaBasedList2`)
- 지역별 여행지 탐색 및 위시리스트 앱 기획 의도로, 시·도(서울, 부산, 경기도, 강원특별자치도, 전북특별자치도, 제주도) 관광지 목록을 조회하고 계정별 보관함에 저장할 수 있게 구성했습니다.

## 2. 기능 및 구성
- **필수 기본 기능 (Firebase 연동)**: 이메일 형식 ID·패스워드(PW)·이름 기반 회원가입 및 로그인, `users/{uid}` 프로필 저장, 로그아웃, 채점용 테스트 계정(`kmoonki@hywoman.ac.kr` / `123456` / `홍길동`) 지원
- **자율 선택 기능**: 지역 칩 기반 관광지 조회, `HtmlElementView` 썸네일 렌더링, Cloud Firestore(`users/{uid}/bookmarks`) 실시간 찜 저장/삭제 및 내 보관함 탭 동기화
- **기술 구성**: Flutter (Web), Firebase Authentication, Cloud Firestore, `http`, `package:web`, GitHub Pages (`/docs`)

## 3. 트러블 슈팅
- **포트 충돌(`errno = 10048`)**: 8081 포트를 점유하던 이전 개발 서버 프로세스를 종료하고 `--web-port 8081`로 재실행했습니다.
- **공공데이터 API 키 주입 및 파싱**: `TOUR_API_KEY`를 `--dart-define`으로 전달하고 `Uri.https` 파라미터와 응답 아이템 파싱(`TourPlace.fromApiJson`)을 정리했습니다.
- **GitHub Pages 배포 경로 복구**: `--base-href="/wish-travel-vault/"` 릴리스 빌드를 `docs/`로 복사하고 저장소 재생성 후 `main` 브랜치 `/docs` 소스로 연결했습니다.
- **웹 지도 SDK 초기화(`kakao is not defined`)**: `web/index.html`에 SDK 스크립트와 도메인(`http://localhost:8081`)을 등록했으나 런타임 로딩 순서 이슈가 남아 `DirectKakaoMap` 폴백 위젯을 적용했으며, 추후 배포 도메인 기준 SDK 로드를 보완할 예정입니다.

## 4. 회고
- Firebase 인증/Firestore 실시간 동기화와 한국관광공사 Open API 연동을 하나의 Flutter Web GitHub Pages 배포 흐름으로 묶어 보았습니다.
- 카카오맵 JS SDK 초기화 타이밍과 릴리스 빌드(`docs/`) 동기화 검증을 자동화하는 점을 추후 개선 과제로 남깁니다.
