Set-Location 'c:\Users\Usuario\Desktop\wallet_unsaac'
if (Test-Path 'check_done.txt') { Remove-Item -LiteralPath 'check_done.txt' -Force }
flutter analyze --no-pub *> check.txt
flutter test *> test.txt
'done' | Out-File -Encoding ascii check_done.txt
