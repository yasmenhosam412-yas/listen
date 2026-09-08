# Sets Firebase secrets on the linked Supabase project (Windows PowerShell).
# Run from repo root:  powershell -ExecutionPolicy Bypass -File .\scripts\set_supabase_secrets.ps1

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$supabase = "C:\Users\CRIZMA MEGA STORE\Downloads\supabase.exe"
if (-not (Test-Path $supabase)) {
  $supabase = "supabase"
}

$saPath = Join-Path $root "serviceAccount.json"
if (-not (Test-Path $saPath)) {
  throw "Missing serviceAccount.json in project root."
}

$webApiKey = "AIzaSyCm3PxZx7C3e55OkAtsceuOt_VpUwR5DiA"
$projectId = "liste-2556d"
$projectRef = "mgvsneoaiwwytwzpjjba"

# One-line JSON. Do not extra-escape quotes; that makes the secret invalid JSON.
$compact = node -e "const fs=require('fs'); process.stdout.write(JSON.stringify(JSON.parse(fs.readFileSync('serviceAccount.json','utf8'))))"
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($compact)) {
  throw "Failed to read serviceAccount.json as JSON."
}

$envFile = Join-Path $root ".env.supabase.secrets"
$utf8 = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText(
  $envFile,
  "FIREBASE_PROJECT_ID=$projectId`nFIREBASE_WEB_API_KEY=$webApiKey`nFIREBASE_SERVICE_ACCOUNT_JSON=$compact`n",
  $utf8
)

Write-Host "Uploading secrets to Supabase project $projectRef ..."
& $supabase secrets set --env-file $envFile --project-ref $projectRef
if ($LASTEXITCODE -ne 0) { throw "secrets set failed" }

Write-Host "Deploying deliver-episode-broadcast ..."
& $supabase functions deploy deliver-episode-broadcast --no-verify-jwt --project-ref $projectRef
if ($LASTEXITCODE -ne 0) { throw "functions deploy failed" }

Write-Host "Deploying deliver-interaction-notification ..."
& $supabase functions deploy deliver-interaction-notification --no-verify-jwt --project-ref $projectRef
if ($LASTEXITCODE -ne 0) { throw "interaction function deploy failed" }

Write-Host "Done. Secrets set and functions deployed."
