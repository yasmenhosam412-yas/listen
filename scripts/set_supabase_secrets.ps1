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

# Single-line JSON (private_key keeps \n escapes from the source file)
$compact = (Get-Content -Raw $saPath | ConvertFrom-Json | ConvertTo-Json -Compress -Depth 20)

# dotenv: double-quoted value; escape \ and "
$escaped = $compact.Replace('\', '\\').Replace('"', '\"')
$envBody = @(
  "FIREBASE_PROJECT_ID=$projectId"
  "FIREBASE_WEB_API_KEY=$webApiKey"
  "FIREBASE_SERVICE_ACCOUNT_JSON=`"$escaped`""
) -join "`n"

$envFile = Join-Path $root ".env.supabase.secrets"
# UTF-8 without BOM (BOM breaks supabase env parser on Windows)
[System.IO.File]::WriteAllText($envFile, $envBody + "`n", [System.Text.UTF8Encoding]::new($false))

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
