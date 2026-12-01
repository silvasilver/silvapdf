param([string] $CraftFontsRoot)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'font-notices.ps1')
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('pdfcraft-font-notices-' + [guid]::NewGuid())
function Assert-Rejected([scriptblock] $Action, [string] $Message) {
  $rejected = $false
  try { & $Action | Out-Null } catch { $rejected = $true }
  if (-not $rejected) { throw "Expected rejection: $Message" }
}
try {
  foreach ($family in 'core', 'other', 'big') {
    New-Item -ItemType Directory -Path (Join-Path $fixture "fonts/$family") -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $fixture "fonts/$family/OFL.txt") -Value 'Synthetic notice fixture'
  }
  $core = 'Core | Regular | fonts/core/face.ttf | Latn | OFL-1.1 | fonts/core/OFL.txt'
  $other = 'Other | Regular | fonts/other/face.ttf | Hang | OFL-1.1 | fonts/other/OFL.txt'
  $big = 'Big | Regular | fonts/big/face.ttf | Hang,Latn | OFL-1.1 | fonts/big/OFL.txt'
  Set-Content (Join-Path $fixture 'fonts/manifest.txt') @('# comment', $core, $core, $other)
  if (@(Get-CraftFontNotices $fixture).Count -ne 2) { throw 'Expected both unique family notices' }
  # A CJK face over the cap is not embedded, so its notice is not staged.
  [IO.File]::WriteAllBytes((Join-Path $fixture 'fonts/big/face.ttf'), (New-Object byte[] ($CraftMaxOtherCjkBytes + 1)))
  Set-Content (Join-Path $fixture 'fonts/manifest.txt') @($core, $other, $big)
  if (@(Get-CraftFontNotices $fixture).Count -ne 2) { throw 'An over-cap CJK face must not stage a notice' }
  Set-Content (Join-Path $fixture 'fonts/manifest.txt') @($core, $other.Replace('fonts/other/OFL.txt', 'fonts/core/OFL.txt'))
  Assert-Rejected { Get-CraftFontNotices $fixture } 'another family cannot supply this notice'
  Set-Content (Join-Path $fixture 'fonts/manifest.txt') @($core, $other)
  Remove-Item (Join-Path $fixture 'fonts/other/OFL.txt')
  Assert-Rejected { Get-CraftFontNotices $fixture } 'one remaining OFL cannot cover another family'
  Set-Content (Join-Path $fixture 'fonts/other/OFL.txt') '' -NoNewline
  Assert-Rejected { Get-CraftFontNotices $fixture } 'empty family notice'
  Set-Content (Join-Path $fixture 'fonts/manifest.txt') @($core, $other.Replace('fonts/other/OFL.txt', '../OFL.txt'))
  Assert-Rejected { Get-CraftFontNotices $fixture } 'notice path escapes font input'
  Set-Content (Join-Path $fixture 'fonts/manifest.txt') 'malformed'
  Assert-Rejected { Get-CraftFontNotices $fixture } 'malformed metadata'
  Remove-Item (Join-Path $fixture 'fonts/manifest.txt')
  Assert-Rejected { Get-CraftFontNotices $fixture } 'manifest missing'
  Assert-CraftFontNoticeNames @('OFL-core.txt', 'OFL-other.txt') @('SHORT.TXT|OFL-core.txt', 'OFL-other.txt')
  Assert-Rejected { Assert-CraftFontNoticeNames @('OFL-core.txt', 'OFL-other.txt') @('OFL-core.txt') } 'MSI lost one staged notice'
  if ($CraftFontsRoot) {
    $actual = @(Get-CraftFontNotices $CraftFontsRoot)
    Write-Output "Verified $($actual.Count) notices from the actual native manifest"
  }
  Write-Output 'Font notice regression checks passed'
} finally {
  Remove-Item -LiteralPath $fixture -Recurse -Force
}
