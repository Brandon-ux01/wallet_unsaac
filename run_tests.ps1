param([string]$Target = '')

Set-Location 'c:\Users\Usuario\Desktop\wallet_unsaac'
foreach ($f in @('test_started.txt','test_done.txt','test.txt','test_summary.txt')) {
  if (Test-Path $f) { Remove-Item -LiteralPath $f -Force }
}
'started' | Out-File -Encoding ascii test_started.txt

$cliArgs = @('test','--no-pub','--reporter','expanded','--timeout','60s')
if ($Target -ne '') { $cliArgs += $Target }
& flutter @cliArgs *> test.txt
$code = $LASTEXITCODE

$keep = Get-Content -LiteralPath 'test.txt' -Encoding Unicode |
  Where-Object { $_ -match '\[E\]|Some tests failed|All tests passed|Expected:|Actual:|Which:|TimeoutException|Test timed out|The following|stack:' } |
  Select-Object -Last 80
$text = ($keep -join "`n") -replace '[^\x09\x0A\x0D\x20-\x7E\xC0-\xFF]', ''
Set-Content -LiteralPath 'test_summary.txt' -Value $text -Encoding utf8
"exit=$code" | Out-File -Encoding ascii test_done.txt
