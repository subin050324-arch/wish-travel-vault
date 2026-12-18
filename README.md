# 가고 싶은 여행지 보관함 (Wish Travel Vault)

지역별 관광 정보를 조회하고, 카카오지도에서 위치를 확인한 뒤 나만의 여행지 보관함에 찜하여 관리할 수 있는 Flutter 웹 애플리케이션입니다.

## 주요 기능
- **사용자 인증 (Firebase Authentication):** 이메일 ID, 비밀번호, 이름을 통한 회원가입 및 로그인, 로그인 사용자 이름 표시
- **지역별 관광지 조회 (한국관광공사 KorService2 API):** 서울, 부산, 경기도, 강원특별자치도, 전북특별자치도, 제주도 관광지 목록 및 대표 이미지 조회
- **지도 시각화 (Kakao Map API):** 조회된 관광지 좌표 기반 마커 표시 및 목록/마커 선택 시 지도 중심 포커스 이동
- **개인 찜 보관함 (Cloud Firestore):** 사용자 UID별 독립된 `bookmarks` 컬렉션에 찜하기, 찜 취소, 실시간 보관함 목록 동기화

## 기술 스택
- **Frontend:** Flutter Web (Dart)
- **Backend / DB:** Firebase Authentication, Cloud Firestore
- **Open API:** 한국관광공사 국문 관광정보 서비스 (`KorService2`), Kakao Maps JavaScript API
- **Deployment:** GitHub Pages

## 실행 방법
```bash
flutter pub get
flutter run -d chrome --web-port=8080 \
  --dart-define=KAKAO_JS_KEY=YOUR_KAKAO_JS_KEY \
  --dart-define=TOUR_API_KEY=YOUR_TOUR_API_KEY