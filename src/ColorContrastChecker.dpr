program ColorContrastChecker;

{
  화면 색 추출이 모든 모니터에서 물리 픽셀 좌표로 정확히 동작하려면
  프로세스를 Per-Monitor V2 DPI 인식으로 설정해야 한다.

  이 Win64 빌드는 매니페스트를 임베드하지 않으므로(매니페스트가 없으면
  OS가 DPI 인식을 잠그지 않는다) 코드에서 직접 설정한다. 반드시 폼 생성 전에 호출한다.
}

uses
  Winapi.Windows,
  Vcl.Forms,
  uMainForm in 'uMainForm.pas' {MainForm},
  WcagContrast in 'WcagContrast.pas',
  ScreenColorPicker in 'ScreenColorPicker.pas',
  ColorFormat in 'ColorFormat.pas',
  MagnifierWindow in 'MagnifierWindow.pas';

{$R *.res}

procedure SetupDpiAwareness;
begin
  // Per-Monitor V2 우선, 미지원 OS(Win10 1703 미만)는 시스템 DPI 인식으로 폴백
  if not SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2) then
  begin
    SetProcessDPIAware;
  end;
end;

begin
  SetupDpiAwareness;
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'Color Contrast Checker';
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
