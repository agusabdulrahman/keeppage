# Run the web app locally. Always port 3000: it is the address registered in
# Supabase (Redirect URLs) and Google Cloud, so login works without editing them.
#   .\tool\run_web.ps1            opens Chrome
#   .\tool\run_web.ps1 edge       opens Edge
param([string]$Device = 'chrome')

$root = Split-Path $PSScriptRoot -Parent
$config = Join-Path $root 'config/supabase.json'
if (-not (Test-Path $config)) {
    Write-Error 'config/supabase.json belum ada. Salin dari config/supabase.example.json lalu isi.'
    exit 1
}

Set-Location $root
flutter run -d $Device --web-port=3000 "--dart-define-from-file=$config"
