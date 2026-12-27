# Run on YOUR Windows computer. Never upload private key files to the repository.
$ErrorActionPreference = 'Stop'
$keytool = Get-Command keytool.exe -ErrorAction SilentlyContinue
if ($keytool) { $exe = $keytool.Source }
elseif (Test-Path "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe") { $exe = "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe" }
else { throw "Java JDK veya Android Studio gerekli. keytool bulunamadi." }
$folder = Join-Path $env:LOCALAPPDATA 'TospikPDF-signing'
New-Item -ItemType Directory -Force $folder | Out-Null
$key = Join-Path $folder 'tospik.p12'
if (!(Test-Path $key)) {
  Write-Host "Kendinize guclu bir sifre secin ve guvenli saklayin. Keytool sifreyi soracak."
  & $exe -genkeypair -v -storetype PKCS12 -keystore $key -alias tospik -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=TospikPDF, O=TospikPDF"
  if ($LASTEXITCODE -ne 0) { throw 'Anahtar olusturulamadi.' }
} else { Write-Host 'Var olan anahtar korunuyor.' }
& $exe -list -v -keystore $key -storetype PKCS12 -alias tospik
if ($LASTEXITCODE -ne 0) { throw 'Anahtar okunamadi.' }
# Encode and copy only to clipboard; do not make a plaintext export file.
[Convert]::ToBase64String([IO.File]::ReadAllBytes($key)) | Set-Clipboard
Write-Host "TOSPIK_KEYSTORE_BASE64 panoya kopyalandi. GitHub Secret olarak yapistirin."
Write-Host "Anahtar konumu: $key"
Write-Host "Yedegini sifreli, guvenli bir yerde saklayin. GitHub repo veya sohbete yuklemeyin."
