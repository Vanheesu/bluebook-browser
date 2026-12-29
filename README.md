# Bluebook Browser (Builder Repository)

`fork-maintainers/iceraven-browser`를 기반으로 **웹페이지 상태표시줄 숨기기** 기능을 추가한 개인용 안드로이드 브라우저 **Bluebook**의 자동 빌드 저장소입니다.

- **앱 이름:** `Bluebook`
- **패키지 ID:** `io.github.vanheesu.bluebook`
- **sharedUserId:** `io.github.vanheesu.bluebook.sharedID`
- **딥링크 스킴:** `bluebook`
- **타겟 ABI:** `arm64-v8a` 단독 빌드
- **확장 프로그램 컬렉션:** `Iceraven_Addon_Collection` 유지 (uBlock Origin 등 전체 확장 호환)
- **상태표시줄 숨김 설정:** `설정 → 사용자 지정 → Others → 상태표시줄 숨기기` (기본값 ON, 상단 스와이프 시 일시 표시)

---

## 저장소 구조

```text
bluebook-browser/
├── .github/
│   └── workflows/
│       └── build-bluebook.yml       # 하루 2회 체크 → 빌드 → 서명 → 릴리즈 → 실패 시 이슈 등록
├── patches/
│   └── 01-hide-status-bar.patch     # 상태표시줄 숨기기 + 설정 스위치 + 펀치홀/전체화면 대응 패치
├── scripts/
│   └── customize-bluebook.sh        # 앱명/패키지 ID/sharedUserId 변경, arm64-v8a 전용화, 패치 적용
├── .gitattributes                   # Linux 빌드용 LF 줄바꿈 강제
├── .gitignore                       # Keystore / APK 실수 커밋 방지
└── README.md
```

---

## ① Keystore 생성 및 Base64 변환 (Windows PowerShell)

> **주의:** 생성한 `.jks` 파일과 비밀번호는 안전한 개인 백업 위치(클라우드 비밀번호 관리자 등)에 반드시 별도 보관하세요. 분실 시 기존 데이터 유지 덮어쓰기 업데이트가 불가능합니다. `.jks` 파일은 절대 Git 저장소에 커밋하지 마세요(`.gitignore`로 차단되어 있습니다).

```powershell
# 1. 저장소 바깥의 안전한 폴더에 서명키 생성
$keystoreDir = "$env:USERPROFILE\.bluebook-keys"
New-Item -ItemType Directory -Force -Path $keystoreDir | Out-Null
$keystorePath = "$keystoreDir\bluebook-release.jks"

# 2. keytool로 RSA 2048비트 키 생성 (E:\Dev\jdk-17\bin\keytool.exe 기준)
& "E:\Dev\jdk-17\bin\keytool.exe" -genkeypair -v `
  -keystore $keystorePath `
  -alias bluebook `
  -keyalg RSA -keysize 2048 -validity 10000

# 3. GitHub Secret 등록용 Base64 문자열을 클립보드에 복사
[Convert]::ToBase64String([IO.File]::ReadAllBytes($keystorePath)) | Set-Clipboard
Write-Host "Base64 signing key copied to clipboard!"
```

---

## ② GitHub 저장소 푸시 및 Secrets 4개 등록

### 1. GitHub Public 저장소 생성
- GitHub에서 **`vanheesu/bluebook-browser`** 공개(Public) 저장소를 생성합니다.

### 2. 로컬 저장소 초기화 및 푸시 (PowerShell)
```powershell
cd E:\AI\dev\Bluebook
git init -b main
git add .
git commit -m "feat: initial Bluebook builder repository"
git remote add origin https://github.com/vanheesu/bluebook-browser.git
git push -u origin main
```

### 3. GitHub Secrets 4개 등록
`https://github.com/vanheesu/bluebook-browser/settings/secrets/actions` → **New repository secret**에서 아래 4개를 등록합니다.

| Secret 이름 | 값 |
| :--- | :--- |
| `BLUEBOOK_SIGNING_KEY` | 위 PowerShell 명령으로 클립보드에 복사한 Base64 문자열 |
| `BLUEBOOK_KEY_ALIAS` | `bluebook` (또는 `-alias`에 지정한 별칭) |
| `BLUEBOOK_KEYSTORE_PASSWORD` | keystore 생성 시 입력한 스토어 비밀번호 |
| `BLUEBOOK_KEY_PASSWORD` | keystore 생성 시 입력한 키 비밀번호 (동일하면 같은 값) |

---

## ③ 첫 수동 빌드 실행 및 Obtainium 등록

### 1. 첫 GitHub Actions 수동 빌드
1. 저장소의 **Actions** 탭 → **Build Bluebook Browser** 선택
2. **Run workflow** 클릭:
   - `force_build`: 체크 해제(첫 빌드는 자동 진행) 또는 체크
   - `upstream_tag`: 비워 두면 최신 Iceraven 릴리즈 사용
3. 빌드 완료 후 **Releases** 탭에 `Bluebook-<버전>-arm64-v8a.apk`와 `.sha256` 파일이 업로드됩니다.
4. 이후 매일 **KST 04:00 / 16:00 (UTC 19:00 / 07:00)**에 자동으로 새 Iceraven 릴리즈를 감지하며, 이미 빌드된 버전은 스킵됩니다.

### 2. 갤럭시 Obtainium 등록
1. Obtainium 앱 실행 → **앱 추가**
2. URL 입력: `https://github.com/vanheesu/bluebook-browser`
3. 추가 및 설치 완료!
4. 이후 새 릴리즈가 발행되면 Obtainium에서 알림을 받고 데이터 유지 상태로 원터치 업데이트할 수 있습니다.

---

## 패치 실패 시 복구 방법

업스트림 Iceraven 소스 구조가 변경되어 빌드가 실패하면 **`build-failure` 라벨의 GitHub Issue**가 자동 생성됩니다.
1. 이슈에 링크된 Actions 로그에서 실패 단계 확인
2. `patches/01-hide-status-bar.patch` 또는 `scripts/customize-bluebook.sh` 수정 후 푸시
3. **Actions → Build Bluebook Browser → Run workflow**로 재실행
