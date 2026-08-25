param(
  [Parameter(Mandatory=$true)][string]$SkillRoot,
  [Parameter(Mandatory=$false)][string]$ZipPath
)

$ErrorActionPreference = 'Stop'
$categories = [ordered]@{ frontmatter=@(); paths=@(); extensions=@(); secrets=@(); 'lesson-structure'=@(); theme=@(); package=@() }
$allowed = @('.md','.txt','.json','.yaml','.yml','.html','.css','.csv','.pdf','.toml','.xml','.xsd','.xsl','.dtd','.ini','.cfg','.env','.js','.cjs','.mjs','.ts','.tsx','.jsx','.vue','.dart','.c','.h','.cpp','.py','.sh','.rb','.go','.rs','.java','.kt','.lua','.sql','.r','.bat','.ps1','.zsh','.bash','.png','.jpg','.jpeg','.svg','.gif','.webp','.ico','.doc','.xls','.ppt','.docx','.xlsx','.pptx','.gitignore')
$maxZipBytes = 100MB
$maxZipEntries = 500

function Add-Failure([string]$Category, [string]$Message) { $categories[$Category] += $Message }
function Read-Utf8([string]$Path) {
  try { return [System.IO.File]::ReadAllText($Path, [System.Text.UTF8Encoding]::new($false, $true)) }
  catch { Add-Failure 'paths' "Unreadable UTF-8 file: $Path"; return $null }
}
function Relative([string]$Root,[string]$Path) {
  $base = [Uri]((Resolve-Path $Root).Path.TrimEnd('\') + '\')
  $target = [Uri](Resolve-Path $Path).Path
  return [Uri]::UnescapeDataString($base.MakeRelativeUri($target).ToString()).Replace('\','/')
}
function Is-Placeholder([string]$Value) { $v=$Value.ToLowerInvariant(); return $v -match '^<[^>]+>$|^(?:your|example|sample|placeholder|changeme|replace|dummy|mock|test|fake|todo|xxx|redacted)$|(?:^|[-_])(?:your|example|sample|placeholder|changeme|replace|dummy|mock|test|fake|todo|xxx|redacted)(?:[-_]|$)' -or $v -match '^(?:x+|\*+|-+)$' }
function Scan-Magic([IO.FileInfo]$File,[string]$Rel) {
  try {
    $b = [IO.File]::ReadAllBytes($File.FullName)
    switch ($File.Extension.ToLowerInvariant()) {
      '.png' { if ($b.Length -lt 8 -or $b[0] -ne 0x89 -or $b[1] -ne 0x50 -or $b[2] -ne 0x4e -or $b[3] -ne 0x47) { Add-Failure 'extensions' "Invalid PNG signature: $Rel" } }
      '.jpg' { if ($b.Length -lt 3 -or $b[0] -ne 0xff -or $b[1] -ne 0xd8 -or $b[2] -ne 0xff) { Add-Failure 'extensions' "Invalid JPEG signature: $Rel" } }
      '.gif' { if ($b.Length -lt 6 -or ([Text.Encoding]::ASCII.GetString($b,0,6) -notmatch '^GIF8[79]a')) { Add-Failure 'extensions' "Invalid GIF signature: $Rel" } }
      '.webp' { if ($b.Length -lt 12 -or ([Text.Encoding]::ASCII.GetString($b,0,4) -ne 'RIFF') -or ([Text.Encoding]::ASCII.GetString($b,8,4) -ne 'WEBP')) { Add-Failure 'extensions' "Invalid WEBP signature: $Rel" } }
      '.ico' { if ($b.Length -lt 4 -or $b[0] -ne 0 -or $b[1] -ne 0 -or $b[2] -ne 1 -or $b[3] -ne 0) { Add-Failure 'extensions' "Invalid ICO signature: $Rel" } }
      '.pdf' { if ($b.Length -lt 5 -or [Text.Encoding]::ASCII.GetString($b,0,5) -ne '%PDF-') { Add-Failure 'extensions' "Invalid PDF signature: $Rel" } }
      '.svg' { try { $s=[IO.File]::ReadAllText($File.FullName,[Text.UTF8Encoding]::new($false,$true)); if ($s -notmatch '(?i)<svg\b') { Add-Failure 'extensions' "Invalid SVG content: $Rel" } } catch { Add-Failure 'extensions' "SVG is not strict UTF-8: $Rel" } }
    }
  } catch { Add-Failure 'extensions' "Cannot inspect binary: $Rel" }
}

try {
  $root = (Resolve-Path -LiteralPath $SkillRoot -ErrorAction Stop).Path
  if (-not (Test-Path -LiteralPath (Join-Path $root 'SKILL.md'))) { Add-Failure 'frontmatter' 'SKILL.md is missing.' }
  $files = @(Get-ChildItem -LiteralPath $root -Recurse -File -Force | Where-Object { $_.FullName -notmatch '[\\/]\.git([\\/]|$)' -and $_.FullName -notmatch '[\\/]\.superpowers([\\/]|$)' })

  foreach ($f in $files) {
    $rel = Relative $root $f.FullName
    if ($rel -match '(^|/)\.\.?(/|$)|(^|/)[A-Za-z]:|^[A-Za-z]:|^/') { Add-Failure 'paths' "Unsafe path: $rel" }
    $extension = $f.Extension.ToLowerInvariant()
    if ($allowed -notcontains $extension -and $f.Name -ne '.gitignore') { Add-Failure 'extensions' "Forbidden extension: $rel" }
    if ($f.Extension.ToLowerInvariant() -in @('.md','.txt','.json','.yaml','.yml','.html','.css','.csv','.toml','.xml','.xsd','.xsl','.dtd','.ini','.cfg','.env','.js','.cjs','.mjs','.ts','.tsx','.jsx','.vue','.dart','.c','.h','.cpp','.py','.sh','.rb','.go','.rs','.java','.kt','.lua','.sql','.r','.bat','.ps1','.zsh','.bash')) {
      $text = Read-Utf8 $f.FullName
      if ($null -ne $text) {
        if ($text.IndexOf([char]0) -ge 0) { Add-Failure 'paths' "NUL byte in text file: $rel" }
        $secretPatterns = @('-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----','AKIA[0-9A-Z]{16}','ghp_[A-Za-z0-9]{20,}','sk-[A-Za-z0-9]{20,}','(?:api[_-]?key|secret|token|password|credential)\s*[:=]\s*["'']?([^\s"'']{12,})')
        foreach ($pattern in $secretPatterns) { if ($text -match "(?im)$pattern") { $value = if ($Matches.Count -gt 1) { $Matches[1] } else { $Matches[0] }; if (-not (Is-Placeholder $value)) { Add-Failure 'secrets' "Possible secret in $rel (use a placeholder)."; break } } }
      }
    }
    if ($f.Extension.ToLowerInvariant() -in @('.png','.jpg','.jpeg','.gif','.webp','.pdf','.ico','.svg')) { Scan-Magic $f $rel }
  }

  $skill = Read-Utf8 (Join-Path $root 'SKILL.md')
  if ($null -ne $skill) {
    if ($skill -notmatch '(?s)^---\s*\r?\n.*?\bname:\s*([^\s]+)\s*\r?\n.*?\bdescription:\s*') { Add-Failure 'frontmatter' 'Frontmatter must contain a valid slug name and description.' }
    else { $slug=$Matches[1]; if ($slug -notmatch '^[\p{L}\p{N}](?:[\p{L}\p{N}-]{0,62})[\p{L}\p{N}]$' -or $slug -cmatch '[A-Z]' -or $slug -match '--' -or $slug -match '(?i)^(admin|api|dashboard|search|auth|me|global|system|static|assets|health)$') { Add-Failure 'frontmatter' "Invalid frontmatter slug: $slug" } }
  }

  $template = Join-Path $root 'assets/lesson-template.html'
  $lessonRef = Join-Path $root 'references/lesson-template-full.md'
  if (-not (Test-Path -LiteralPath $template)) { Add-Failure 'lesson-structure' 'assets/lesson-template.html is missing.' }
  if (-not (Test-Path -LiteralPath $lessonRef)) { Add-Failure 'lesson-structure' 'references/lesson-template-full.md is missing.' }
  if (Test-Path -LiteralPath $template) {
    $html = Read-Utf8 $template
    $cssPath = Join-Path $root 'assets/lesson-styles.css'
    if (Test-Path -LiteralPath $cssPath) { $html += "`n" + (Read-Utf8 $cssPath) }
    foreach ($step in 1..7) { if ($html -notmatch "STEP\s*$step") { Add-Failure 'lesson-structure' "lesson-template.html is missing STEP $step." } }
    if (($html -split '(?i)Teach Back|Recognition|Transfer|Creation').Count -lt 5) { Add-Failure 'lesson-structure' 'lesson-template.html must include four output layers.' }
    if ($html -notmatch '(?i)quiz') { Add-Failure 'lesson-structure' 'lesson-template.html must include quiz hooks.' }
    if ($html -notmatch '(?i)lesson') { Add-Failure 'lesson-structure' 'lesson-template.html must expose lesson content placeholders.' }
  }
  if (Test-Path -LiteralPath $lessonRef) {
    $md = Read-Utf8 $lessonRef
    foreach ($step in 1..7) { if ($md -notmatch "STEP\s*$step") { Add-Failure 'lesson-structure' "lesson-template-full.md is missing STEP $step." } }
    if (($md -split '(?i)Teach Back|Recognition|Transfer|Creation').Count -lt 5) { Add-Failure 'lesson-structure' 'lesson-template-full.md must include four output layers.' }
    if ($md -notmatch '(?is)(?:quiz[\s\S]{0,200}5|5[\s\S]{0,200}quiz)') { Add-Failure 'lesson-structure' 'lesson-template-full.md must require five quiz questions.' }
    if ($md -notmatch '(?i)quiz') { Add-Failure 'lesson-structure' 'lesson-template-full.md must include quiz guidance.' }
  }

  if (Test-Path -LiteralPath $template) {
    $html = Read-Utf8 $template
    $cssPath = Join-Path $root 'assets/lesson-styles.css'
    if (Test-Path -LiteralPath $cssPath) { $html += "`n" + (Read-Utf8 $cssPath) }
    foreach ($token in @('--project-accent','--project-bg-gradient','backdrop-filter','@media')) { if ($html -notmatch [regex]::Escape($token)) { Add-Failure 'theme' "Template missing theme feature: $token" } }
    if ($html -notmatch '(?is)@media\s*\([^)]*(?:max-width|width)[^)]*\)[^{]*\{') { Add-Failure 'theme' 'Template missing responsive mobile media query.' }
    if ($html -notmatch '(?i)(bottom-sheet|mobile-sheet|mobile-card|drawer|popover)') { Add-Failure 'theme' 'Template missing mobile pop-up card selector.' }
  }

  if ($ZipPath) {
    if (-not (Test-Path -LiteralPath $ZipPath)) { Add-Failure 'package' "ZIP not found: $ZipPath" }
    else {
      $zip = Get-Item -LiteralPath $ZipPath
      if ($zip.Length -gt $maxZipBytes) { Add-Failure 'package' "ZIP exceeds $([math]::Round($maxZipBytes/1MB)) MB." }
      try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $archive = [IO.Compression.ZipFile]::OpenRead($zip.FullName)
        if ($archive.Entries.Count -gt $maxZipEntries) { Add-Failure 'package' "ZIP contains too many entries ($($archive.Entries.Count))." }
        $skillEntries = @($archive.Entries | Where-Object { $_.FullName -match '(^|/)SKILL\.md$' })
        if ($skillEntries.Count -ne 1) { Add-Failure 'package' "ZIP must contain exactly one SKILL.md (found $($skillEntries.Count))." }
        foreach ($entry in $archive.Entries) {
          if ([string]::IsNullOrWhiteSpace($entry.FullName) -or $entry.FullName -match '\\|(^|/)\.\.?(/|$)|(^|/)[A-Za-z]:|^/') { Add-Failure 'package' "ZIP contains unsafe path: $($entry.FullName)" }
          $entryExt = [IO.Path]::GetExtension($entry.FullName).ToLowerInvariant()
          if ($entryExt -eq '.zip') { Add-Failure 'package' "ZIP contains nested ZIP: $($entry.FullName)" }
          if ($allowed -notcontains $entryExt -and -not $entry.FullName.EndsWith('/') -and [IO.Path]::GetFileName($entry.FullName) -ne '.gitignore') { Add-Failure 'package' "ZIP contains forbidden extension: $($entry.FullName)" }
          if ($entry.Length -gt 10MB) { Add-Failure 'package' "ZIP entry exceeds 10 MB: $($entry.FullName)" }
          if ($entry.FullName -match '(?i)(^|/)SKILL\.md$' -and $entry.FullName -notmatch '^(?:SKILL\.md|[^/]+/SKILL\.md)$') { Add-Failure 'package' "SKILL.md must be at root or one package directory: $($entry.FullName)" }
          if (-not $entry.FullName.EndsWith('/')) {
            try {
              $ms = New-Object IO.MemoryStream; $stream=$entry.Open(); $stream.CopyTo($ms); $stream.Dispose(); $bytes=$ms.ToArray(); $ms.Dispose()
              if ($entryExt -in @('.md','.txt','.json','.yaml','.yml','.html','.css','.csv','.js','.cjs','.mjs','.ts','.tsx','.jsx','.vue','.dart','.c','.h','.cpp','.py','.sh','.rb','.go','.rs','.java','.kt','.lua','.sql','.r','.bat','.ps1','.zsh','.bash','.xml','.xsd','.xsl','.dtd','.ini','.cfg','.env','.toml')) {
                try { $txt=([Text.UTF8Encoding]::new($false,$true)).GetString($bytes); if ($txt.IndexOf([char]0) -ge 0) { Add-Failure 'package' "ZIP text entry contains NUL: $($entry.FullName)" }; if ($txt -match '(?im)(ghp_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|-----BEGIN [^-]+ PRIVATE KEY-----|(?:api[_-]?key|secret|token|password|credential)\s*[:=]\s*["'']?([^\s"'']{12,}))') { $v=if($Matches[2]){$Matches[2]}else{$Matches[1]}; if(-not (Is-Placeholder $v)){Add-Failure 'package' "ZIP text entry contains credential pattern: $($entry.FullName)"} } } catch { Add-Failure 'package' "ZIP text entry is not strict UTF-8: $($entry.FullName)" }
              }
              if ($entryExt -eq '.svg') { try { $svg=([Text.UTF8Encoding]::new($false,$true)).GetString($bytes); if ($svg -notmatch '(?i)<svg\b') { Add-Failure 'package' "Invalid SVG content: $($entry.FullName)" } } catch { Add-Failure 'package' "SVG is not strict UTF-8: $($entry.FullName)" } }
              if ($entryExt -in @('.png','.jpg','.jpeg','.gif','.webp','.pdf','.ico')) {
                $sig = if($entryExt -eq '.png'){ $bytes.Length -ge 8 -and ($bytes[0..7] -join ',') -eq '137,80,78,71,13,10,26,10' } elseif($entryExt -in @('.jpg','.jpeg')){$bytes.Length -ge 3 -and $bytes[0]-eq 255 -and $bytes[1]-eq 216 -and $bytes[2]-eq 255} elseif($entryExt -eq '.gif'){ $bytes.Length -ge 4 -and [Text.Encoding]::ASCII.GetString($bytes,0,4) -eq 'GIF8' } elseif($entryExt -eq '.webp'){$bytes.Length -ge 12 -and [Text.Encoding]::ASCII.GetString($bytes,0,4)-eq 'RIFF' -and [Text.Encoding]::ASCII.GetString($bytes,8,4)-eq 'WEBP'} elseif($entryExt -eq '.pdf'){[Text.Encoding]::ASCII.GetString($bytes,0,[Math]::Min(4,$bytes.Length)) -eq '%PDF'} else {$bytes.Length -ge 4 -and $bytes[0]-eq 0 -and $bytes[1]-eq 0 -and $bytes[2]-eq 1 -and $bytes[3]-eq 0}; if(-not $sig){Add-Failure 'package' "Invalid binary signature: $($entry.FullName)"}
              }
            } catch { Add-Failure 'package' "Cannot inspect ZIP entry: $($entry.FullName)" }
          }
        }
        $archive.Dispose()
      } catch { Add-Failure 'package' "Cannot inspect ZIP: $($_.Exception.Message)" }
    }
  }
} catch { Add-Failure 'paths' "Validator error: $($_.Exception.Message)" }

$failed = $false
Write-Output 'PRES Skill validation report'
foreach ($name in $categories.Keys) {
  if ($categories[$name].Count -eq 0) { Write-Output "[$name] PASS" }
  else { $failed = $true; Write-Output "[$name] FAIL"; foreach ($m in $categories[$name]) { Write-Output "  - $m" } }
}
if ($failed) { exit 1 } else { exit 0 }
