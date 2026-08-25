param([Parameter(Mandatory=$true)][string]$Root)
$ErrorActionPreference = 'Stop'
$files = @(Get-ChildItem -LiteralPath $Root -Recurse -File -Include *.md,*.html,*.css,*.js,*.ps1 | Where-Object { $_.Name -ne 'security-regression.ps1' })
$text = ($files | ForEach-Object { Get-Content -Raw -LiteralPath $_.FullName }) -join "`n"
$failures = [System.Collections.Generic.List[string]]::new()
if ($text -match '(?i)fonts\.googleapis\.com|fonts\.gstatic\.com') { $failures.Add('external Google Fonts reference remains') }
foreach ($blocked in @('cl'+'aude','open'+'ai','anthr'+'opic')) { if ($text -match "(?i)\b$blocked\b") { $failures.Add('banned platform/model naming remains') } }
if ($text -match '(?i)\.innerHTML\s*=|\.innerHTML\s*\+=') { $failures.Add('dynamic innerHTML assignment remains') }
$malicious = @('<scr'+'ipt>alert(1)</scr'+'ipt>','on'+'click="alert(1)"','java'+'script:alert(1)','![x]('+'https://evil.example/x.png)')
foreach ($sample in $malicious) {
  if ($text.Contains($sample)) { $failures.Add("malicious sample leaked: $sample") }
}
if ($failures.Count) { $failures | ForEach-Object { Write-Output "FAIL: $_" }; exit 1 }
Write-Output 'PASS: security regression checks'
