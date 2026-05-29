unit ScreenColorPicker;

{
  화면 색 추출 엔진 (재사용 컴포넌트)

  · 가상 스크린 전체(멀티 모니터·음수 좌표 포함)에서 임의 좌표의 픽셀 색을 읽는다.
  · 50ms 타이머로 현재 커서 위치 색을 실시간 통지한다(OnCursorColor).

  Spy++식 드래그 선택은 폼이 마우스 캡처(SetCapture)로 직접 처리하고
  이 엔진의 ColorAt / CursorColor로 픽셀을 읽는다. 별도의 전역 훅은 필요 없다.

  핵심 결정 — 수정 시 되돌리지 말 것
    · CreateDC('DISPLAY')로 가상 스크린 전체를 포괄한다.
      GetDC(0)은 주 모니터 원점 기준이라 보조 모니터의 음수 좌표에서 실패(CLR_INVALID)한다.
    · 프로세스가 Per-Monitor V2 DPI 인식이어야 좌표가 물리 픽셀로 일치한다(.dpr에서 설정).
}

interface

{$REGION 'uses'}
uses
  Winapi.Windows,
  System.Classes,
  System.UITypes,
  Vcl.Graphics,
  Vcl.ExtCtrls;
{$ENDREGION}

type
  /// <summary>실시간 커서 색이 갱신될 때 발생하는 이벤트.</summary>
  TScreenColorEvent = procedure(ASender: TObject; const AColor: TColor) of object;

  /// <summary>화면 어디서든 픽셀 색을 읽는 엔진.</summary>
  TScreenColorPicker = class
  private
    FDisplayDC: HDC;
    FLastCursorColor: TColor;
    FTimer: TTimer;

    FOnCursorColor: TScreenColorEvent;
    procedure TimerTick(ASender: TObject);
  public
    /// <summary>엔진을 생성한다. 가상 스크린 DC와 실시간 커서 타이머를 준비한다.</summary>
    constructor Create;

    /// <summary>DC와 타이머를 정리한다.</summary>
    destructor Destroy; override;

    /// <summary>지정한 스크린 좌표의 픽셀 색을 읽는다.</summary>
    /// <param name="APoint">가상 스크린 좌표 (음수 가능)</param>
    /// <param name="AColor">읽은 색. 실패 시 clBlack.</param>
    /// <returns>읽기에 성공하면 True, CLR_INVALID(읽기 실패)면 False</returns>
    function ColorAt(const APoint: TPoint; out AColor: TColor): Boolean;

    /// <summary>현재 마우스 커서 위치의 픽셀 색을 읽는다.</summary>
    /// <param name="AColor">읽은 색. 실패 시 clBlack.</param>
    /// <returns>읽기에 성공하면 True</returns>
    function CursorColor(out AColor: TColor): Boolean;

    /// <summary>실시간 커서 색이 갱신될 때(50ms 주기) 발생.</summary>
    property OnCursorColor: TScreenColorEvent read FOnCursorColor write FOnCursorColor;
  end;

implementation

{$REGION 'TScreenColorPicker'}
constructor TScreenColorPicker.Create;
begin
  inherited Create;
  FLastCursorColor := clNone;

  // 가상 스크린 전체를 포괄하는 DC (음수 좌표 포함). 수명 동안 1회만 생성한다.
  FDisplayDC := CreateDC('DISPLAY', nil, nil, nil);

  FTimer := TTimer.Create(nil);
  FTimer.Interval := 50;
  FTimer.OnTimer := TimerTick;
  FTimer.Enabled := True;
end;

destructor TScreenColorPicker.Destroy;
begin
  FTimer.Free;

  if FDisplayDC <> 0 then
  begin
    DeleteDC(FDisplayDC);
    FDisplayDC := 0;
  end;

  inherited Destroy;
end;

function TScreenColorPicker.ColorAt(const APoint: TPoint; out AColor: TColor): Boolean;
begin
  var LPixel := GetPixel(FDisplayDC, APoint.X, APoint.Y);
  if LPixel = CLR_INVALID then
  begin
    AColor := clBlack;
    Result := False;
    Exit;
  end;

  AColor := RGB(GetRValue(LPixel), GetGValue(LPixel), GetBValue(LPixel));
  Result := True;
end;

function TScreenColorPicker.CursorColor(out AColor: TColor): Boolean;
begin
  var LPoint: TPoint;
  if not GetCursorPos(LPoint) then
  begin
    AColor := clBlack;
    Result := False;
    Exit;
  end;

  Result := ColorAt(LPoint, AColor);
end;

procedure TScreenColorPicker.TimerTick(ASender: TObject);
begin
  if not Assigned(FOnCursorColor) then
  begin
    Exit;
  end;

  var LColor: TColor;
  if not CursorColor(LColor) then
  begin
    Exit;
  end;

  if LColor <> FLastCursorColor then
  begin
    FLastCursorColor := LColor;
    FOnCursorColor(Self, LColor);
  end;
end;
{$ENDREGION}

end.
