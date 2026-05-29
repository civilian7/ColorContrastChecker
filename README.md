# Color Contrast Checker

화면 어디서든 마우스로 색을 집어 두 색상 간 **WCAG 2.1 명도 대비**를 검사하는 Delphi VCL 데스크톱 도구.
WebAIM Contrast Checker / Colour Contrast Analyser(CCA)의 데스크톱 클론.

## 주요 기능

- **Spy++ 방식 드래그 색 추출**: 십자 버튼을 누른 채 드래그 → 화면 어디서든(다른 앱·바탕화면·멀티 모니터) 색을 집고, 버튼을 놓는 순간 확정
- **확대 돋보기**: 드래그 중 커서 옆에 원형 확대경(격자·중앙 표시·HEX) 표시
- **WCAG 2.1 명도 대비율 + 등급(AA / AAA / AA Large)** 자동 판정
- **다중 포맷 색값**: `#RRGGBB`(HTML) · `rgb(r, g, b)`(CSS) · `$00BBGGRR`(Delphi) · `0xRRGGBB`(C/C++) — 읽기전용 입력란 + 복사 버튼
- **멀티 모니터 정확도**: 가상 스크린 DC + Per-Monitor V2 DPI 인식으로 음수 좌표·배율 모니터에서도 정확

## 다운로드

실행 파일은 [Releases](../../releases) 에서 내려받으세요 (Win64).

## 빌드

- Win64, Delphi 13 (Studio 37.0)
- ```
  rsvars.bat
  msbuild src\ColorContrastChecker.dproj /p:Config=Release /p:Platform=Win64
  ```
- 출력: 실행 파일 → `bin\`, 중간 산출물(.dcu) → `dcu\`

## 폴더 구조

```
ColorContrastChecker/
  bin/   빌드된 실행 파일
  dcu/   컴파일 중간 산출물
  doc/   설계·구현 문서
  src/   소스 (.dpr .dproj .pas .res)
```

자세한 설계·구현 노트는 [`doc/Claude.md`](doc/Claude.md) 참고.
