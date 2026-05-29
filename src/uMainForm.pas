unit uMainForm;

{
  Color Contrast Checker — 메인 폼

  화면 어디서든 마우스 커서로 색을 집어 두 색상의 WCAG 2.1 명도 대비를 검사한다.

  이 유닛의 책임은 UI 생성과 연결뿐이다.
    · 색 추출(가상 스크린 DC) : ScreenColorPicker 유닛
    · 휘도·대비·등급 계산       : WcagContrast 유닛
    · 색값 문자열 변환          : ColorFormat 유닛
    · 폼은 위 유닛을 연결하고 결과를 표시하며, 드래그 색 선택 제스처를 처리한다.

  색 선택 (Spy++ 방식)
    1. 색상 카드의 십자 버튼(TSpeedButton, 포커스 없음)을 누른 채 드래그
    2. 커서를 원하는 색 위로 옮기면 색이 실시간으로 변함 (커서는 십자선)
    3. 마우스 버튼을 놓는 순간 그 위치의 색으로 확정
    누르는 동안 폼이 마우스를 캡처(SetCapture)하므로 다른 창·바탕화면·멀티 모니터 위에서도 동작한다.

  색값은 4가지 포맷의 읽기전용 입력란으로 표시되어 선택·복사할 수 있다.
    · #RRGGBB (HTML/CSS) · rgb(r, g, b) (CSS) · $00BBGGRR (Delphi) · 0xRRGGBB (C/C++)
}

interface

{$REGION 'uses'}
uses
  Winapi.Messages,
  System.Classes,
  System.UITypes,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  ScreenColorPicker,
  MagnifierWindow;
{$ENDREGION}

type
  TPickTarget = (
    ptNone,
    ptForeground,
    ptBackground
  );

  TMainForm = class(TForm)
    procedure FormCreate(ASender: TObject);
    procedure FormDestroy(ASender: TObject);
  private
    FBtn1: TPanel;
    FBtn2: TPanel;
    FC1Cpp: TEdit;
    FC1Css: TEdit;
    FC1Delphi: TEdit;
    FC1Html: TEdit;
    FC1Lum: TLabel;
    FC2Cpp: TEdit;
    FC2Css: TEdit;
    FC2Delphi: TEdit;
    FC2Html: TEdit;
    FC2Lum: TLabel;
    FCard1: TPanel;
    FCard2: TPanel;
    FCardCursor: TPanel;
    FCardResult: TPanel;
    FColor1: TColor;
    FColor2: TColor;
    FCurCpp: TEdit;
    FCurCss: TEdit;
    FCurDelphi: TEdit;
    FCurHtml: TEdit;
    FCurLum: TLabel;
    FDragging: Boolean;
    FLblGradeAA: TLabel;
    FLblGradeAAA: TLabel;
    FLblGradeAALarge: TLabel;
    FLblRatio: TLabel;
    FLblStatus: TLabel;
    FMagnifier: TMagnifierWindow;
    FPickTarget: TPickTarget;
    FPicker: TScreenColorPicker;
    FPnlStatus: TPanel;
    FPrevBig: TLabel;
    FPrevBox: TPanel;
    FPrevSml: TLabel;
    FSwatch1: TPanel;
    FSwatch2: TPanel;
    FSwatchCursor: TPanel;
    procedure BeginPickDrag;
    procedure BuildUI;
    procedure CopyClick(ASender: TObject);
    procedure EditClick(ASender: TObject);
    procedure FinishPickDrag;
    procedure FormMouseMove(ASender: TObject; AShift: TShiftState; AX, AY: Integer);
    procedure FormMouseUp(ASender: TObject; AButton: TMouseButton;
                AShift: TShiftState; AX, AY: Integer);
    procedure HandleCursorColor(ASender: TObject; const AColor: TColor);
    procedure PickMouseDown(ASender: TObject; AButton: TMouseButton;
                AShift: TShiftState; AX, AY: Integer);
    procedure SampleAtCursor;
    procedure UpdateColorDisplay(const AIsForeground: Boolean; const AColor: TColor);
    procedure UpdateContrast;
    procedure UpdateCursorDisplay(const AColor: TColor);
    procedure WMCaptureChanged(var AMsg: TMessage); message WM_CAPTURECHANGED;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.dfm}

{$REGION 'uses'}
uses
  Winapi.Windows,
  System.SysUtils,
  Vcl.Graphics,
  Vcl.Clipbrd,
  Vcl.Buttons,
  WcagContrast,
  ColorFormat;
{$ENDREGION}

const
  // UI 색상 팔레트
  C_BG = $00F4F5F7;
  C_CARD = $00FFFFFF;
  C_ACCENT = $00B03030;
  C_DARK = $00202030;
  C_MID = $006C757D;
  C_OK = $00267326;
  C_WARN = $001480CC;
  C_FAIL = $00990000;
  C_EDIT = $00F7F7F7;

  C_OK_STRONG = $00008800;

  STATUS_READY = '준비  —  카드의 십자 버튼을 누른 채 원하는 색 위로 드래그한 뒤 버튼을 놓으세요.';
  STATUS_DRAGGING = '● 드래그 중  —  원하는 색 위에서 마우스 버튼을 놓으면 확정됩니다.';

{$REGION 'TMainForm'}
procedure TMainForm.FormCreate(ASender: TObject);
begin
  FColor1 := clWhite;
  FColor2 := clBlack;
  FPickTarget := ptNone;
  FDragging := False;

  BuildUI;

  UpdateColorDisplay(True, FColor1);
  UpdateColorDisplay(False, FColor2);
  UpdateContrast;

  // 폼 드래그 제스처 연결 (캡처 중 WM_MOUSEMOVE / WM_LBUTTONUP가 폼으로 전달됨)
  OnMouseMove := FormMouseMove;
  OnMouseUp := FormMouseUp;

  FPicker := TScreenColorPicker.Create;
  FPicker.OnCursorColor := HandleCursorColor;

  FMagnifier := TMagnifierWindow.CreateNew(Self);
end;

procedure TMainForm.FormDestroy(ASender: TObject);
begin
  FPicker.Free;
end;

procedure TMainForm.BeginPickDrag;
begin
  FDragging := True;
  Screen.Cursor := crCross;
  SetCapture(Handle);
  FLblStatus.Caption := STATUS_DRAGGING;
  SampleAtCursor;
end;

procedure TMainForm.BuildUI;

  function MakeLabel(const AParent: TWinControl; const ACaption: string;
    const AX, AY, ASize: Integer; const ABold: Boolean; const AColor: TColor): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := AParent;
    Result.Caption := ACaption;
    Result.Left := AX;
    Result.Top := AY;
    Result.Font.Size := ASize;
    if ABold then
    begin
      Result.Font.Style := [fsBold];
    end
    else
    begin
      Result.Font.Style := [];
    end;
    Result.Font.Color := AColor;
    Result.AutoSize := True;
    Result.Transparent := True;
  end;

  // 라벨 우측에 우측정렬로 표시하는 보조 라벨(등급 임계값 등)
  function MakeRange(const AParent: TWinControl; const AText: string;
    const AX, AY, ARightEdge: Integer): TLabel;
  begin
    Result := MakeLabel(AParent, AText, AX, AY, 11, False, C_MID);
    Result.AutoSize := False;
    Result.Alignment := taRightJustify;
    Result.Width := ARightEdge - AX;
  end;

  function MakeCard(const AX, AY, AWidth, AHeight: Integer): TPanel;
  begin
    Result := TPanel.Create(Self);
    Result.Parent := Self;
    Result.Left := AX;
    Result.Top := AY;
    Result.Width := AWidth;
    Result.Height := AHeight;
    Result.Color := C_CARD;
    Result.BevelOuter := bvNone;
    Result.BorderStyle := bsSingle;
    Result.Caption := '';
  end;

  function MakeSwatch(const AParent: TWinControl; const AX, AY, AWidth, AHeight: Integer;
    const AColor: TColor): TPanel;
  begin
    Result := TPanel.Create(Self);
    Result.Parent := AParent;
    Result.Left := AX;
    Result.Top := AY;
    Result.Width := AWidth;
    Result.Height := AHeight;
    Result.Color := AColor;
    Result.BevelOuter := bvNone;
    Result.Caption := '';
  end;

  function MakeFormatEdit(const AParent: TWinControl; const APrefix: string;
    const ALabelX, AEditX, AEditWidth, ACopyX, ACopyWidth, AY: Integer): TEdit;
  begin
    MakeLabel(AParent, APrefix, ALabelX, AY + 4, 10, False, C_MID);
    Result := TEdit.Create(Self);
    Result.Parent := AParent;
    Result.Left := AEditX;
    Result.Top := AY;
    Result.Width := AEditWidth;
    Result.ReadOnly := True;
    Result.Color := C_EDIT;
    Result.Font.Name := 'Consolas';
    Result.Font.Size := 10;
    Result.OnClick := EditClick;
    Result.OnEnter := EditClick;

    var LCopy := TSpeedButton.Create(Self);
    LCopy.Parent := AParent;
    LCopy.Caption := '복사';
    LCopy.Left := ACopyX;
    LCopy.Top := AY;
    LCopy.Width := ACopyWidth;
    LCopy.Height := Result.Height;
    LCopy.Font.Size := 9;
    // 복사 대상 에디트를 Tag에 보관해 CopyClick에서 참조한다 (Win64에서 Tag는 64비트)
    LCopy.Tag := NativeInt(Pointer(Result));
    LCopy.OnClick := CopyClick;
  end;

  function MakePickButton(const AParent: TWinControl; const ACaption: string;
    const AX, AY, AWidth, AHeight: Integer): TPanel;
  begin
    // TPanel은 눌림 상태(bsDown)가 없어 드래그 후 눌린 채로 남는 문제가 원천적으로 없다.
    Result := TPanel.Create(Self);
    Result.Parent := AParent;
    Result.Caption := ACaption;
    Result.Left := AX;
    Result.Top := AY;
    Result.Width := AWidth;
    Result.Height := AHeight;
    Result.Font.Size := 10;
    Result.BevelOuter := bvRaised;   // 버튼처럼 보이게
    Result.ParentBackground := False;
    Result.OnMouseDown := PickMouseDown;
  end;

  procedure BuildHeader;
  begin
    var LPanel := TPanel.Create(Self);
    LPanel.Parent := Self;
    LPanel.Align := alTop;
    LPanel.Height := 66;
    LPanel.Color := C_ACCENT;
    LPanel.BevelOuter := bvNone;
    LPanel.Caption := '';
    MakeLabel(LPanel, '색상 명도 대비 검사기', 22, 10, 15, True, clWhite);
    MakeLabel(LPanel, 'WCAG 2.1 기준  ·  십자 버튼을 드래그해 화면 어디서든 색을 추출',
      24, 40, 9, False, $00FFCCCC);
  end;

begin
  Caption := 'Color Contrast Checker';
  ClientWidth := 864;
  ClientHeight := 616;   // 하단 여백을 상단(12px)과 동일하게
  Position := poScreenCenter;
  Color := C_BG;
  Font.Name := 'Segoe UI';
  Font.Size := 9;

  BuildHeader;

  var LClientW := ClientWidth;
  var LHalfW := (LClientW - 54) div 2;
  var LCol1 := 18;
  var LCol2 := 36 + LHalfW;
  var LRow1 := 78;
  var LRow1H := 252;
  var LRow2 := LRow1 + LRow1H + 12;
  var LRow2H := 232;

  // 색상 카드 내부 포맷 행 좌표
  var LLabelX := 104;
  var LEditX := 152;
  var LCopyW := 46;
  var LCopyX := LHalfW - 12 - LCopyW;   // 카드 오른쪽 끝에서 12px 안쪽
  var LEditW := LCopyX - 6 - LEditX;    // 에디트와 복사 버튼 사이 6px

  // ── 색상 1 카드 (좌상, 전경) ──
  FCard1 := MakeCard(LCol1, LRow1, LHalfW, LRow1H);
  MakeLabel(FCard1, '▌ 색상 1  —  전경 (Foreground)', 10, 12, 11, True, C_ACCENT);
  FSwatch1 := MakeSwatch(FCard1, 10, 44, 84, 84, FColor1);
  FC1Lum := MakeLabel(FCard1, '상대 휘도: 1.0000', 10, 136, 9, False, C_MID);
  FC1Html := MakeFormatEdit(FCard1, 'HTML', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 44);
  FC1Css := MakeFormatEdit(FCard1, 'CSS', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 78);
  FC1Delphi := MakeFormatEdit(FCard1, 'Delphi', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 112);
  FC1Cpp := MakeFormatEdit(FCard1, 'C/C++', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 146);
  FBtn1 := MakePickButton(FCard1, '🎯  드래그하여 색상 1 추출', 10, 202, LHalfW - 20, 40);

  // ── 색상 2 카드 (우상, 배경) ──
  FCard2 := MakeCard(LCol2, LRow1, LHalfW, LRow1H);
  MakeLabel(FCard2, '▌ 색상 2  —  배경 (Background)', 10, 12, 11, True, $00555555);
  FSwatch2 := MakeSwatch(FCard2, 10, 44, 84, 84, FColor2);
  FC2Lum := MakeLabel(FCard2, '상대 휘도: 0.0000', 10, 136, 9, False, C_MID);
  FC2Html := MakeFormatEdit(FCard2, 'HTML', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 44);
  FC2Css := MakeFormatEdit(FCard2, 'CSS', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 78);
  FC2Delphi := MakeFormatEdit(FCard2, 'Delphi', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 112);
  FC2Cpp := MakeFormatEdit(FCard2, 'C/C++', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 146);
  FBtn2 := MakePickButton(FCard2, '🎯  드래그하여 색상 2 추출', 10, 202, LHalfW - 20, 40);

  // ── 결과 카드 (좌하) : 미리보기 + (좌)대비율 / (우)등급 ──
  FCardResult := MakeCard(LCol1, LRow2, LHalfW, LRow2H);
  FPrevBox := MakeSwatch(FCardResult, 10, 12, LHalfW - 20, 74, FColor2);
  FPrevBig := MakeLabel(FPrevBox, 'Aa  가나다', 16, 12, 19, True, FColor1);
  FPrevSml := MakeLabel(FPrevBox, '본문 텍스트 미리보기 (소형)', 16, 46, 10, False, FColor1);

  // 좌측: 대비율
  MakeLabel(FCardResult, '명도 대비율', 16, 98, 10, False, C_MID);
  FLblRatio := MakeLabel(FCardResult, '21.00 : 1', 16, 118, 30, True, C_OK);

  // 우측: WCAG 등급(좌) + 임계값(우, 우측정렬)
  MakeLabel(FCardResult, 'WCAG 2.1 접근성 등급', 210, 98, 10, False, C_MID);
  FLblGradeAA := MakeLabel(FCardResult, 'AA  ✓', 210, 120, 12, True, C_OK);
  MakeRange(FCardResult, '≥ 4.5:1', 300, 122, LHalfW - 12);
  FLblGradeAAA := MakeLabel(FCardResult, 'AAA  ✓', 210, 146, 12, True, C_OK);
  MakeRange(FCardResult, '≥ 7.0:1', 300, 148, LHalfW - 12);
  FLblGradeAALarge := MakeLabel(FCardResult, 'AA Large  ✓', 210, 172, 12, True, C_OK);
  MakeRange(FCardResult, '≥ 3.0:1', 300, 174, LHalfW - 12);

  // ── 커서 카드 (우하, 실시간) : 색상 카드와 동일하게 에디트 + 복사 ──
  FCardCursor := MakeCard(LCol2, LRow2, LHalfW, LRow2H);
  MakeLabel(FCardCursor, '🖱  현재 커서 위치 색상  (실시간)', 10, 12, 11, True, C_MID);
  FSwatchCursor := MakeSwatch(FCardCursor, 10, 44, 84, 84, clSilver);
  FCurLum := MakeLabel(FCardCursor, '상대 휘도: 0.5271', 10, 136, 9, False, C_MID);
  FCurHtml := MakeFormatEdit(FCardCursor, 'HTML', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 44);
  FCurCss := MakeFormatEdit(FCardCursor, 'CSS', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 78);
  FCurDelphi := MakeFormatEdit(FCardCursor, 'Delphi', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 112);
  FCurCpp := MakeFormatEdit(FCardCursor, 'C/C++', LLabelX, LEditX, LEditW, LCopyX, LCopyW, 146);

  // 상태바
  FPnlStatus := TPanel.Create(Self);
  FPnlStatus.Parent := Self;
  FPnlStatus.Align := alBottom;
  FPnlStatus.Height := 30;
  FPnlStatus.Color := $00DDE1E5;
  FPnlStatus.BevelOuter := bvNone;
  FPnlStatus.Caption := '';
  FLblStatus := MakeLabel(FPnlStatus, STATUS_READY, 12, 8, 9, False, $004A4A4A);
end;

procedure TMainForm.CopyClick(ASender: TObject);
begin
  var LEdit := TEdit(Pointer((ASender as TSpeedButton).Tag));
  Clipboard.AsText := LEdit.Text;
  FLblStatus.Caption := Format('복사됨  —  %s', [LEdit.Text]);
end;

procedure TMainForm.EditClick(ASender: TObject);
begin
  (ASender as TEdit).SelectAll;
end;

procedure TMainForm.FinishPickDrag;
begin
  FDragging := False;
  Screen.Cursor := crDefault;
  ReleaseCapture;
  FPickTarget := ptNone;
  FMagnifier.HideMagnifier;
  FLblStatus.Caption := STATUS_READY;
end;

procedure TMainForm.FormMouseMove(ASender: TObject; AShift: TShiftState; AX, AY: Integer);
begin
  if not FDragging then
  begin
    Exit;
  end;

  SampleAtCursor;
end;

procedure TMainForm.FormMouseUp(ASender: TObject; AButton: TMouseButton;
  AShift: TShiftState; AX, AY: Integer);
begin
  if not FDragging then
  begin
    Exit;
  end;

  if AButton <> mbLeft then
  begin
    Exit;
  end;

  SampleAtCursor;
  FinishPickDrag;
end;

procedure TMainForm.HandleCursorColor(ASender: TObject; const AColor: TColor);
begin
  UpdateCursorDisplay(AColor);
end;

procedure TMainForm.PickMouseDown(ASender: TObject; AButton: TMouseButton;
  AShift: TShiftState; AX, AY: Integer);
begin
  if AButton <> mbLeft then
  begin
    Exit;
  end;

  if ASender = FBtn1 then
  begin
    FPickTarget := ptForeground;
  end
  else
  begin
    FPickTarget := ptBackground;
  end;

  BeginPickDrag;
end;

procedure TMainForm.SampleAtCursor;
begin
  if FPickTarget = ptNone then
  begin
    Exit;
  end;

  var LPoint: TPoint;
  if not GetCursorPos(LPoint) then
  begin
    Exit;
  end;

  var LColor: TColor;
  if not FPicker.ColorAt(LPoint, LColor) then
  begin
    Exit;
  end;

  if FPickTarget = ptForeground then
  begin
    FColor1 := LColor;
    UpdateColorDisplay(True, LColor);
  end
  else
  begin
    FColor2 := LColor;
    UpdateColorDisplay(False, LColor);
  end;

  UpdateContrast;
  FMagnifier.Track(LPoint, LColor);
end;

procedure TMainForm.UpdateColorDisplay(const AIsForeground: Boolean; const AColor: TColor);
begin
  var LLum := TWcagContrast.RelativeLuminance(AColor);
  if AIsForeground then
  begin
    FSwatch1.Color := AColor;
    FC1Html.Text := TColorFormat.HtmlHex(AColor);
    FC1Css.Text := TColorFormat.CssRgb(AColor);
    FC1Delphi.Text := TColorFormat.DelphiHex(AColor);
    FC1Cpp.Text := TColorFormat.CppHex(AColor);
    FC1Lum.Caption := Format('상대 휘도: %.4f', [LLum]);
    FPrevBig.Font.Color := AColor;
    FPrevSml.Font.Color := AColor;
  end
  else
  begin
    FSwatch2.Color := AColor;
    FC2Html.Text := TColorFormat.HtmlHex(AColor);
    FC2Css.Text := TColorFormat.CssRgb(AColor);
    FC2Delphi.Text := TColorFormat.DelphiHex(AColor);
    FC2Cpp.Text := TColorFormat.CppHex(AColor);
    FC2Lum.Caption := Format('상대 휘도: %.4f', [LLum]);
    FPrevBox.Color := AColor;
  end;
end;

procedure TMainForm.UpdateContrast;

  function Mark(const APass: Boolean; const AName: string): string;
  begin
    if APass then
    begin
      Result := AName + '  ✓';
    end
    else
    begin
      Result := AName + '  ✗';
    end;
  end;

  function GradeColor(const APass: Boolean): TColor;
  begin
    if APass then
    begin
      Result := C_OK;
    end
    else
    begin
      Result := C_FAIL;
    end;
  end;

begin
  var LResult := TWcagContrast.Evaluate(FColor1, FColor2);

  FLblRatio.Caption := Format('%.2f : 1', [LResult.Ratio]);
  if LResult.Ratio >= WCAG_AAA_NORMAL then
  begin
    FLblRatio.Font.Color := C_OK;
  end
  else
  if LResult.Ratio >= WCAG_AA_NORMAL then
  begin
    FLblRatio.Font.Color := C_OK_STRONG;
  end
  else
  if LResult.Ratio >= WCAG_AA_LARGE then
  begin
    FLblRatio.Font.Color := C_WARN;
  end
  else
  begin
    FLblRatio.Font.Color := C_FAIL;
  end;

  FLblGradeAA.Caption := Mark(LResult.PassAA, 'AA');
  FLblGradeAA.Font.Color := GradeColor(LResult.PassAA);
  FLblGradeAAA.Caption := Mark(LResult.PassAAA, 'AAA');
  FLblGradeAAA.Font.Color := GradeColor(LResult.PassAAA);
  FLblGradeAALarge.Caption := Mark(LResult.PassAALarge, 'AA Large');
  FLblGradeAALarge.Font.Color := GradeColor(LResult.PassAALarge);
end;

procedure TMainForm.UpdateCursorDisplay(const AColor: TColor);
begin
  FSwatchCursor.Color := AColor;
  FCurHtml.Text := TColorFormat.HtmlHex(AColor);
  FCurCss.Text := TColorFormat.CssRgb(AColor);
  FCurDelphi.Text := TColorFormat.DelphiHex(AColor);
  FCurCpp.Text := TColorFormat.CppHex(AColor);
  FCurLum.Caption := Format('상대 휘도: %.4f', [TWcagContrast.RelativeLuminance(AColor)]);
end;

procedure TMainForm.WMCaptureChanged(var AMsg: TMessage);
begin
  // 드래그 중 캡처가 예기치 않게 해제되면(Alt+Tab 등) 상태를 안전하게 되돌린다.
  if FDragging then
  begin
    FDragging := False;
    Screen.Cursor := crDefault;
    FPickTarget := ptNone;
    FMagnifier.HideMagnifier;
    FLblStatus.Caption := STATUS_READY;
  end;

  inherited;
end;
{$ENDREGION}

end.
