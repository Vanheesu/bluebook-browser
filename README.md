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
