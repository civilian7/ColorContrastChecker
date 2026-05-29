unit WcagContrast;

{
  WCAG 2.1 명도 대비 계산 (순수 로직)

  Windows API·VCL·UI에 의존하지 않고 TColor 값만으로 계산하므로
  어떤 프로젝트에서도 재사용·테스트할 수 있다.

  기준 문서
    · 상대 휘도   : WCAG 2.1 §1.4.3 (Relative Luminance)
    · 대비율      : (L_밝음 + 0.05) / (L_어두움 + 0.05)
    · 등급 임계값 : AA 4.5:1 / AAA 7.0:1 / AA Large 3.0:1
}

interface

{$REGION 'uses'}
uses
  System.UITypes;
{$ENDREGION}

const
  /// <summary>일반 텍스트 AA 등급 최소 대비율.</summary>
  WCAG_AA_NORMAL = 4.5;

  /// <summary>일반 텍스트 AAA 등급 최소 대비율.</summary>
  WCAG_AAA_NORMAL = 7.0;

  /// <summary>큰/굵은 텍스트 AA Large 등급 최소 대비율.</summary>
  WCAG_AA_LARGE = 3.0;

type
  /// <summary>WCAG 2.1 명도 대비 달성 등급.</summary>
  TWcagGrade = (
    wgFail,
    wgAALarge,
    wgAA,
    wgAAA
  );

  /// <summary>TWcagGrade를 표시용 문자열로 변환한다.</summary>
  TWcagGradeHelper = record helper for TWcagGrade
    /// <summary>등급의 사람이 읽는 이름을 반환한다 (예: 'AA', 'AA Large', 'Fail').</summary>
    /// <returns>등급 표시 문자열</returns>
    function ToString: string;
  end;

  /// <summary>두 색상에 대한 WCAG 대비 평가 결과 값 타입.</summary>
  TContrastResult = record
    /// <summary>명도 대비율 (1.0 ~ 21.0).</summary>
    Ratio: Double;

    /// <summary>일반 텍스트 AA(≥4.5:1) 통과 여부.</summary>
    PassAA: Boolean;

    /// <summary>일반 텍스트 AAA(≥7.0:1) 통과 여부.</summary>
    PassAAA: Boolean;

    /// <summary>큰/굵은 텍스트 AA Large(≥3.0:1) 통과 여부.</summary>
    PassAALarge: Boolean;

    /// <summary>통과한 등급 중 가장 높은 등급을 반환한다.</summary>
    /// <returns>달성한 최고 등급. 어느 것도 통과하지 못하면 wgFail.</returns>
    function HighestGrade: TWcagGrade;
  end;

  /// <summary>WCAG 2.1 명도 대비 계산 함수 모음 (모두 순수 함수).</summary>
  TWcagContrast = record
  public
    /// <summary>주어진 색상의 sRGB 상대 휘도를 계산한다.</summary>
    /// <param name="AColor">대상 색상. 시스템 색 인덱스가 아닌 구체 RGB 값이어야 한다.</param>
    /// <returns>상대 휘도 (0.0 ~ 1.0)</returns>
    class function RelativeLuminance(const AColor: TColor): Double; static;

    /// <summary>두 색상 간 명도 대비율을 계산한다.</summary>
    /// <param name="AColor1">첫 번째 색상</param>
    /// <param name="AColor2">두 번째 색상</param>
    /// <returns>명도 대비율 (1.0 ~ 21.0). 인자 순서와 무관하게 항상 1.0 이상.</returns>
    class function ContrastRatio(const AColor1, AColor2: TColor): Double; static;

    /// <summary>전경/배경 색상을 평가하여 대비율과 등급 통과 여부를 반환한다.</summary>
    /// <param name="AForeground">전경(글자) 색상</param>
    /// <param name="ABackground">배경 색상</param>
    /// <returns>대비율과 AA/AAA/AA Large 통과 여부를 담은 결과</returns>
    class function Evaluate(const AForeground, ABackground: TColor): TContrastResult; static;
  end;

implementation

{$REGION 'uses'}
uses
  System.Math;
{$ENDREGION}

{$REGION 'TWcagGradeHelper'}
function TWcagGradeHelper.ToString: string;
begin
  case Self of
    wgAAA:
    begin
      Result := 'AAA';
    end;

    wgAA:
    begin
      Result := 'AA';
    end;

    wgAALarge:
    begin
      Result := 'AA Large';
    end;
  else
    begin
      Result := 'Fail';
    end;
  end;
end;
{$ENDREGION}

{$REGION 'TContrastResult'}
function TContrastResult.HighestGrade: TWcagGrade;
begin
  if PassAAA then
  begin
    Result := wgAAA;
    Exit;
  end;

  if PassAA then
  begin
    Result := wgAA;
    Exit;
  end;

  if PassAALarge then
  begin
    Result := wgAALarge;
    Exit;
  end;

  Result := wgFail;
end;
{$ENDREGION}

{$REGION 'TWcagContrast'}
class function TWcagContrast.ContrastRatio(const AColor1, AColor2: TColor): Double;
begin
  var LLum1 := RelativeLuminance(AColor1);
  var LLum2 := RelativeLuminance(AColor2);

  if LLum1 >= LLum2 then
  begin
    Result := (LLum1 + 0.05) / (LLum2 + 0.05);
  end
  else
  begin
    Result := (LLum2 + 0.05) / (LLum1 + 0.05);
  end;
end;

class function TWcagContrast.Evaluate(const AForeground, ABackground: TColor): TContrastResult;
begin
  Result.Ratio := ContrastRatio(AForeground, ABackground);
  Result.PassAA := Result.Ratio >= WCAG_AA_NORMAL;
  Result.PassAAA := Result.Ratio >= WCAG_AAA_NORMAL;
  Result.PassAALarge := Result.Ratio >= WCAG_AA_LARGE;
end;

class function TWcagContrast.RelativeLuminance(const AColor: TColor): Double;

  // sRGB 채널(0..255)을 선형 광량으로 변환한다.
  function Linearize(const AChannel: Integer): Double;
  begin
    var LValue := AChannel / 255.0;
    if LValue <= 0.04045 then
    begin
      Result := LValue / 12.92;
    end
    else
    begin
      Result := Power((LValue + 0.055) / 1.055, 2.4);
    end;
  end;

begin
  // TColor 하위 24비트는 $00BBGGRR 순서
  var LColor := AColor and $00FFFFFF;
  var LRed := LColor and $FF;
  var LGreen := (LColor shr 8) and $FF;
  var LBlue := (LColor shr 16) and $FF;
  Result := 0.2126 * Linearize(LRed)
          + 0.7152 * Linearize(LGreen)
          + 0.0722 * Linearize(LBlue);
end;
{$ENDREGION}

end.
