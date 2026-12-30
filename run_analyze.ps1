Set-Location 'c:\Users\Usuario\Desktop\wallet_unsaac'
foreach ($f in @('analyze.txt','analyze_summary.txt','analyze_done.txt')) {
  if (Test-Path $f) { Remove-Item -LiteralPath $f -Force }
}

& flutter analyze --no-pub *> analyze.txt
$code = $LASTEXITCODE

$keep = Get-Content -LiteralPath 'analyze.txt' -Encoding Unicode |
  Where-Object { $_ -match 'issues? found|No issues found' } |
  Select-Object -Last 5
$text = ($keep -join "`n") -replace '[^\x09\x0A\x0D\x20-\x7E\xC0-\xFF]', ''
Set-Content -LiteralPath 'analyze_summary.txt' -Value $text -Encoding utf8
"exit=$code" | Out-File -Encoding ascii analyze_done.txt
