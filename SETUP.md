# 달려라 모몽가 — 웹 배포 설정 (GitHub Pages + Firebase)

## 1. Firebase (랭킹 데이터베이스) — 무료 Spark 요금제로 충분
1. https://console.firebase.google.com 에서 **프로젝트 추가** (예: momonga-run). 애널리틱스는 꺼도 됩니다.
2. 왼쪽 **빌드 > Authentication > 시작하기 > 로그인 방법 > 익명** → 사용 설정 → 저장
3. **빌드 > Firestore Database > 데이터베이스 만들기** → 위치 `asia-northeast3 (서울)` → **프로덕션 모드**
4. Firestore의 **규칙** 탭에 이 폴더의 `firestore.rules` 내용을 통째로 붙여넣고 **게시**
5. 톱니바퀴 **프로젝트 설정 > 내 앱 > 웹(</>)** 으로 앱 등록 → 나오는 설정에서 `apiKey`, `projectId` 두 값을 `config.js`에 넣기
   (apiKey는 공개용 값이라 깃허브에 올려도 됩니다. 실제 보안은 규칙이 담당해요.)

## 2. GitHub Pages
1. GitHub에서 새 저장소 만들기 (예: `momonga-run`, Public)
2. 이 폴더 파일 전부 업로드 (index.html이 저장소 맨 위에 있어야 함)
3. 저장소 **Settings > Pages > Branch: main / (root)** → Save
4. 1~2분 뒤 `https://<아이디>.github.io/momonga-run/` 로 접속

## 동작 방식
- 처음 들어온 사람은 자동으로 익명 로그인 → 닉네임만 입력하면 랭킹 등록
- 각자 자기 기록 칸만 쓸 수 있고(위조 불가), 랭킹은 누구나 실시간(15초 간격) 확인
- 랭킹 화면 위에 **누적 방문자 · 방문 · 플레이 수** 표시 (릴스/포트폴리오 지표용)
- 고객센터 의견은 Firebase 콘솔 Firestore의 `feedback` 컬렉션에서 확인
- 이상한 기록은 콘솔에서 `scores` 문서를 지우면 됩니다
