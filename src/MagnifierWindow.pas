unit MagnifierWindow;

{
  색 추출 돋보기 (Spy++식 확대경)

  드래그로 색을 고르는 동안 커서 옆에 떠서, 커서 주변 화면을 원형으로 확대하고
  격자·중앙 픽셀 표시·HEX 값을 그린다.

  · 창 자체를 원형 리전(SetWindowRgn)으로 잘라 동그라미만 보인다(사각 코너 없음).
  · HEX 값은 원 안쪽 아래에 어두운 띠 위로 표시한다.
  · 포커스/활성을 가져가지 않는다(WS_EX_NOACTIVATE) → 메인 폼의 마우스 캡처를 방해하지 않음.
  · CreateDC('DISPLAY')로 가상 스크린 전체를 캡처하므로 멀티 모니터·음수 좌표에서도 동작.
}

interface

{$REGION 'uses'}
uses
  Winapi.Windows,
  System.Classes,
  System.UITypes,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Graphics;
{$ENDREGION}

type
  /// <summary>커서 주변 화면을 확대해 보여주는 원형 돋보기 창.</summary>
  TMagnifierWindow = class(TForm)
  private
    FColor: TColor;
    FSrcPoint: TPoint;
  protected
    procedure CreateParams(var AParams: TCreateParams); override;
    procedure CreateWnd; override;
    procedure Paint; override;
  public
    /// <summary>돋보기 창을 생성한다(숨김 상태).</summary>
    constructor CreateNew(AOwner: TComponent; ADummy: Integer = 0); override;

    /// <summary>지정한 스크린 좌표를 중심으로 돋보기를 표시·갱신한다.</summary>
    /// <param name="ACursor">확대 중심이 될 스크린 좌표(물리 픽셀)</param>
    /// <param name="AColor">표시할 현재 색</param>
    procedure Track(const ACursor: TPoint; const AColor: TColor);

    /// <summary>돋보기를 숨긴다.</summary>
    procedure HideMagnifier;
  end;

implementation

{$REGION 'uses'}
uses
  System.SysUtils,
  ColorFormat;
{$ENDREGION}

const
  MAG_SRC = 15;                    // 확대할 원본 픽셀 수(가로/세로)
  MAG_ZOOM = 10;                   // 확대 배율
  MAG_DIAM = MAG_SRC * MAG_ZOOM;   // 원 지름 = 창 크기
  MAG_OFFSET = 26;                 // 커서로부터의 오프셋

{$REGION 'TMagnifierWindow'}
constructor TMagnifierWindow.CreateNew(AOwner: TComponent; ADummy: Integer);
begin
  inherited CreateNew(AOwner, ADummy);
  BorderStyle := bsNone;
  Color := clBlack;
  DoubleBuffered := True;
  Width := MAG_DIAM;
  Height := MAG_DIAM;
  Visible := False;
end;

procedure TMagnifierWindow.CreateParams(var AParams: TCreateParams);
begin
  inherited CreateParams(AParams);
  // 활성을 가져가지 않고 항상 위에, 작업표시줄에 표시하지 않는다.
  AParams.ExStyle := AParams.ExStyle or WS_EX_TOPMOST or WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE;
end;

procedure TMagnifierWindow.CreateWnd;
begin
  inherited CreateWnd;
  // 창을 동그라미만 남기고 잘라낸다(리전 소유권은 OS로 넘어가므로 따로 해제하지 않음).
  SetWindowRgn(Handle, CreateEllipticRgn(0, 0, MAG_DIAM + 1, MAG_DIAM + 1), True);
end;

procedure TMagnifierWindow.HideMagnifier;
begin
  SetWindowPos(Handle, 0, 0, 0, 0, 0,
    SWP_HIDEWINDOW or SWP_NOACTIVATE or SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER);
end;

procedure TMagnifierWindow.Paint;
begin
  var LClip := CreateEllipticRgn(0, 0, MAG_DIAM + 1, MAG_DIAM + 1);
  SelectClipRgn(Canvas.Handle, LClip);
  try
    // 화면 확대
    var LDisplay := CreateDC('DISPLAY', nil, nil, nil);
    try
      SetStretchBltMode(Canvas.Handle, COLORONCOLOR);   // 픽셀이 또렷하게
      StretchBlt(Canvas.Handle, 0, 0, MAG_DIAM, MAG_DIAM,
        LDisplay, FSrcPoint.X - MAG_SRC div 2, FSrcPoint.Y - MAG_SRC div 2,
        MAG_SRC, MAG_SRC, SRCCOPY);
    finally
      DeleteDC(LDisplay);
    end;

    // 격자
    Canvas.Pen.Color := $00404040;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 1;
    for var I := 0 to MAG_SRC do
    begin
      Canvas.MoveTo(I * MAG_ZOOM, 0);
      Canvas.LineTo(I * MAG_ZOOM, MAG_DIAM);
      Canvas.MoveTo(0, I * MAG_ZOOM);
      Canvas.LineTo(MAG_DIAM, I * MAG_ZOOM);
    end;

    // 중앙 픽셀(추출 대상) — 빨간 사각형
    var LCenter := (MAG_SRC div 2) * MAG_ZOOM;
    Canvas.Brush.Style := bsClear;
    Canvas.Pen.Color := clRed;
    Canvas.Pen.Width := 2;
    Canvas.Rectangle(LCenter, LCenter, LCenter + MAG_ZOOM + 1, LCenter + MAG_ZOOM + 1);

    // 원 안쪽 아래: 어두운 띠 + HEX
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := clBlack;
    Canvas.FillRect(Rect(0, MAG_DIAM - 32, MAG_DIAM, MAG_DIAM - 6));
    Canvas.Font.Name := 'Consolas';
    Canvas.Font.Size := 11;
    Canvas.Font.Style := [fsBold];
    Canvas.Font.Color := clWhite;
    Canvas.Brush.Style := bsClear;
    var LHex := TColorFormat.HtmlHex(FColor);
    Canvas.TextOut((MAG_DIAM - Canvas.TextWidth(LHex)) div 2, MAG_DIAM - 30, LHex);
  finally
    SelectClipRgn(Canvas.Handle, 0);
    DeleteObject(LClip);
  end;

  // 원 테두리
  Canvas.Pen.Color := $00A0A0A0;
  Canvas.Pen.Width := 1;
  Canvas.Brush.Style := bsClear;
  Canvas.Ellipse(0, 0, MAG_DIAM, MAG_DIAM);
end;

procedure TMagnifierWindow.Track(const ACursor: TPoint; const AColor: TColor);
begin
  FSrcPoint := ACursor;
  FColor := AColor;

  // 커서가 있는 모니터의 경계(음수 좌표·멀티 모니터 포함) — VCL TMonitor로 읽는다.
  var LMonitor := Screen.MonitorFromPoint(ACursor);
  var LMinX := LMonitor.Left;
  var LMinY := LMonitor.Top;
  var LMaxX := LMonitor.Left + LMonitor.Width - MAG_DIAM;
  var LMaxY := LMonitor.Top + LMonitor.Height - MAG_DIAM;

  // 기본은 커서 우하단. 공간이 부족하면 좌/상으로 뒤집고, 그래도 넘치면 경계로 보정한다.
  // (오프셋이 확대 원본 영역보다 크므로 좌/상으로 뒤집어도 돋보기가 원본을 가리지 않는다.)
  var LX := ACursor.X + MAG_OFFSET;
  var LY := ACursor.Y + MAG_OFFSET;

  if LX > LMaxX then
  begin
    LX := ACursor.X - MAG_OFFSET - MAG_DIAM;
  end;

  if LY > LMaxY then
  begin
    LY := ACursor.Y - MAG_OFFSET - MAG_DIAM;
  end;

  if LX < LMinX then
  begin
    LX := LMinX;
  end;

  if LY < LMinY then
  begin
    LY := LMinY;
  end;

  // 활성·캡처에 영향 주지 않도록 SWP_NOACTIVATE.
  SetWindowPos(Handle, HWND_TOPMOST, LX, LY, MAG_DIAM, MAG_DIAM,
    SWP_NOACTIVATE or SWP_SHOWWINDOW);
  Invalidate;
  Update;   // 즉시 다시 그려 커서를 부드럽게 따라가도록
end;
{$ENDREGION}

end.
