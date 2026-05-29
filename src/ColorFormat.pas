unit ColorFormat;

{
  TColor를 여러 언어/플랫폼에서 그대로 쓸 수 있는 문자열로 변환 (재사용 유닛)

  지원 표기
    · HtmlHex  : #RRGGBB          (HTML/CSS)
    · CssRgb   : rgb(r, g, b)      (CSS)
    · DelphiHex: $00BBGGRR         (Delphi TColor 리터럴)
    · CppHex   : 0xRRGGBB          (C/C++ 16진 상수)
}

interface

{$REGION 'uses'}
uses
  System.UITypes;
{$ENDREGION}

type
  /// <summary>TColor를 여러 표기법 문자열로 변환하는 함수 모음 (모두 순수 함수).</summary>
  TColorFormat = record
  public
    /// <summary>C/C++ 16진 상수 표기로 변환한다.</summary>
    /// <param name="AColor">대상 색상</param>
    /// <returns>0xRRGGBB 형식 문자열 (예: 0xFF8040)</returns>
    class function CppHex(const AColor: TColor): string; static;

    /// <summary>CSS rgb() 함수 표기로 변환한다.</summary>
    /// <param name="AColor">대상 색상</param>
    /// <returns>rgb(r, g, b) 형식 문자열 (예: rgb(255, 128, 64))</returns>
    class function CssRgb(const AColor: TColor): string; static;

    /// <summary>Delphi TColor 리터럴 표기로 변환한다.</summary>
    /// <param name="AColor">대상 색상</param>
    /// <returns>$00BBGGRR 형식 문자열 (예: $004080FF)</returns>
    class function DelphiHex(const AColor: TColor): string; static;

    /// <summary>HTML/CSS 16진 표기로 변환한다.</summary>
    /// <param name="AColor">대상 색상</param>
    /// <returns>#RRGGBB 형식 문자열 (예: #FF8040)</returns>
    class function HtmlHex(const AColor: TColor): string; static;
  end;

implementation

{$REGION 'uses'}
uses
  System.SysUtils,
  Winapi.Windows,
  Vcl.Graphics;
{$ENDREGION}

{$REGION 'TColorFormat'}
class function TColorFormat.CppHex(const AColor: TColor): string;
begin
  var LRgb := ColorToRGB(AColor);
  Result := Format('0x%.2X%.2X%.2X',
    [GetRValue(LRgb), GetGValue(LRgb), GetBValue(LRgb)]);
end;

class function TColorFormat.CssRgb(const AColor: TColor): string;
begin
  var LRgb := ColorToRGB(AColor);
  Result := Format('rgb(%d, %d, %d)',
    [GetRValue(LRgb), GetGValue(LRgb), GetBValue(LRgb)]);
end;

class function TColorFormat.DelphiHex(const AColor: TColor): string;
begin
  // TColor의 하위 24비트는 $00BBGGRR 순서다.
  var LRgb := ColorToRGB(AColor);
  Result := Format('$00%.2X%.2X%.2X',
    [GetBValue(LRgb), GetGValue(LRgb), GetRValue(LRgb)]);
end;

class function TColorFormat.HtmlHex(const AColor: TColor): string;
begin
  var LRgb := ColorToRGB(AColor);
  Result := Format('#%.2X%.2X%.2X',
    [GetRValue(LRgb), GetGValue(LRgb), GetBValue(LRgb)]);
end;
{$ENDREGION}

end.
