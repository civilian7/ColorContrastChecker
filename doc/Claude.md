# Color Contrast Checker

화면 어디서든 마우스로 색을 집어 두 색상 간 **WCAG 2.1 명도 대비**를 검사하는 Delphi VCL 데스크톱 도구.
WebAIM Contrast Checker / Colour Contrast Analyser(CCA)의 데스크톱 클론.

## 목적

디자이너·개발자가 "이 글자색과 배경색이 시각 약자도 읽을 만큼 충분히 대비되는가"를
**자기 앱뿐 아니라 다른 앱·브라우저·바탕화면을 포함한 화면 어디서든** 확인하고,
그 색값을 여러 언어/플랫폼 포맷으로 복사할 수 있게 한다.

## 사용 흐름 (Spy++ 방식 드래그 선택)

1. 색상 카드의 **십자 버튼(`TPanel` 기반, 포커스 없음)** 을 누른 채 드래그
2. 커서를 원하는 색 위로 옮기면 색이 **실시간**으로 변함 (커서는 **십자선**, 옆에 확대 **돋보기** 표시)
3. 마우스 버튼을 **놓는 순간** 그 위치의 색으로 **확정**
4. 색상 1(전경) / 색상 2(배경)에 대해 각각 수행
5. **명도 대비율**과 **WCAG 등급(AA/AAA/AA Large)** 자동 판정, 텍스트 미리보기 표시
6. 색값을 4가지 포맷 읽기전용 입력란에서 선택·복사

누르는 동안 폼이 마우스를 **캡처(`SetCapture`)** 하므로 다른 창·바탕화면·멀티 모니터 위에서도 동작한다.
커서 위치 색은 별도로 항상 실시간 표시된다(하단 커서 카드, 50ms).

## 색값 포맷 (복사 가능)

각 색상 카드는 4가지 포맷의 **읽기전용 `TEdit`** 으로 색값을 표시한다.
각 입력란 옆 **`복사` 버튼**으로 클립보드에 복사하며(상태바에 복사 내용 표시), 입력란을 클릭하면 전체 선택되어 Ctrl+C로도 복사할 수 있다.

| 포맷 | 표기 | 용도 |
|---|---|---|
| HTML | `#RRGGBB` | HTML/CSS |
| CSS | `rgb(r, g, b)` | CSS |
| Delphi | `$00BBGGRR` | Delphi TColor 리터럴 |
| C/C++ | `0xRRGGBB` | C/C++ 16진 상수 |

## 등급 기준 (WCAG 2.1 §1.4.3 / §1.4.6)

| 등급 | 기준 | 대상 |
|---|---|---|
| AA | ≥ 4.5 : 1 | 일반 텍스트 |
| AAA | ≥ 7.0 : 1 | 일반 텍스트(강화) |
| AA Large | ≥ 3.0 : 1 | 굵은체 18px+ 또는 일반 24px+ |

```
상대 휘도 L = 0.2126·R + 0.7152·G + 0.0722·B   (sRGB 선형화 후)
대비율      = (L_밝음 + 0.05) / (L_어두움 + 0.05)
```

## 폴더 구조

```
ColorContrastChecker/
  bin/   빌드된 실행파일 (ColorContrastChecker.exe)
  dcu/   컴파일 중간 산출물 (.dcu)
  doc/   문서 (이 파일)
  src/   소스 (.dpr .dproj .pas .dfm .res)
```

## 소스 구성 — 책임 분리

로직은 재사용 가능한 유닛으로 분리되어 있고, 폼은 UI 생성·연결·드래그 제스처만 담당한다.

| 파일 | 역할 | 의존 |
|---|---|---|
| `WcagContrast.pas` | **순수 계산**: 휘도·대비율·등급 | 없음 (TColor만) |
| `ColorFormat.pas` | **색값 문자열 변환**: HTML/CSS/Delphi/C++ 표기 | 없음 (TColor만) |
| `MagnifierWindow.pas` | **돋보기 창**: 커서 주변 확대·격자·중앙 표시·HEX (활성/캡처 비간섭) | VCL |
| `ScreenColorPicker.pas` | **화면 색 추출 엔진**: 가상 스크린 DC + 실시간 커서 타이머 | VCL |
| `uMainForm.pas` | **UI + 연결 + 드래그 제스처**: 위 유닛을 묶고 마우스 캡처로 색 선택 | 위 셋 |
| `ColorContrastChecker.dpr` | 진입점 + DPI 인식 설정 | |

데이터 흐름:
```
TScreenColorPicker.OnCursorColor → 폼: 커서 카드 갱신 (항상)
[십자 버튼 드래그] → 폼 SetCapture → FormMouseMove/Up → picker.CursorColor
                   → WcagContrast.Evaluate / ColorFormat.* → 결과·색값 표시
```

## 핵심 구현 — 전 화면 색 추출 (가장 까다로운 부분)

WCAG 계산은 단순하다. 실제 난점은 "멀티 모니터에서 화면 어디든 정확히 색을 집기"다.
**아래 결정들은 수정 시 되돌리지 말 것.**

### 1. 드래그 선택 — 마우스 캡처 (Spy++ 방식)
`TPanel` 기반 버튼의 `OnMouseDown`에서 `SetCapture(Form.Handle)` → 폼이 모든 마우스 입력을 받는다.
드래그 중 `FormMouseMove`가 실시간으로 색을 갱신하고, `FormMouseUp`(버튼 놓음)에서 확정한다.
캡처가 다른 창/모니터 위 입력까지 폼으로 보내므로 별도의 전역 훅이 필요 없다.
`Screen.Cursor := crCross`로 십자선 표시, `WM_CAPTURECHANGED`로 캡처 유실(Alt+Tab 등) 시 상태를 안전 복구한다.
> 픽 버튼은 **`TPanel`** 로 만든다. `TButton`은 포커스를 가져가고, `TSpeedButton`은 캡처를 가로채면
> 눌림(`bsDown`) 상태가 깔끔히 풀리지 않아 눌린 채로 남는다. `TPanel`은 눌림 상태 자체가 없어 이 문제가 없다.
> 과거의 전역 `WH_MOUSE_LL` 훅 방식은 이 캡처 방식으로 대체되어 제거되었다.

### 2. 음수 좌표(가상 스크린) — CreateDC('DISPLAY')
`GetDC(0)`은 주 모니터 원점(0,0) 기준이라, 주 모니터 왼쪽/위쪽 보조 모니터의
음수 좌표에서 `GetPixel`이 `CLR_INVALID($FFFFFFFF)`를 반환한다.
→ `CreateDC('DISPLAY', nil, nil, nil)`가 가상 스크린 전체를 포괄한다(생성자 1회 생성, 소멸자 `DeleteDC`).

### 3. DPI 인식 — Per-Monitor V2 (정확성의 핵심)
배율 ≠100% 모니터에서 좌표/픽셀이 어긋나지 않도록 프로세스를 Per-Monitor V2 인식으로 설정한다.
이 Win64 빌드는 **매니페스트를 임베드하지 않으므로**(`.dproj`의 `AppDPIAwarenessMode`는 Win64에서 무효),
`.dpr`에서 폼 생성 전에 **코드로** 설정한다:
```pascal
if not SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2) then
  SetProcessDPIAware;
```
런타임 검증: 프로세스 DPI 인식 = Per-Monitor.

## 오류 처리

- **픽셀 추출 실패(CLR_INVALID)**: `ColorAt`가 `False` 반환 → 해당 샘플은 무시(조용히 검정으로 폴백하지 않음)

## 빌드

- Win64, Delphi 13 (Studio 37.0) — dcc64
- 명령:
  ```
  rsvars.bat
  msbuild src\ColorContrastChecker.dproj /p:Config=Debug /p:Platform=Win64
  ```
- 출력: 실행파일 → `bin\`, 중간 산출물(.dcu) → `dcu\`
- 현재 상태: 경고 0 · 에러 0
