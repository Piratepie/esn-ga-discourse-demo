<#
.SYNOPSIS
  ESN General Assembly Discourse Demo — One-Command Launcher (Windows PowerShell)

.DESCRIPTION
  Restores the complete ESN-branded General Assembly Discourse demo (database +
  official ESN logos, 11 custom avatars, and embedded visuals) into a local
  discourse_dev Docker container.

  Recommended on Windows: run via WSL2 for best Docker bind-mount performance,
  or point -ContainerName to an already-running discourse_dev container.
#>
param(
    [string]$ContainerName = "discourse_dev",
    [switch]$RestoreOnly
)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$BackupDump = Join-Path $ScriptDir "backup\discourse_development.dump"
$BackupUploads = Join-Path $ScriptDir "backup\uploads.tar.gz"

Write-Host "==> ESN General Assembly Discourse Demo Launcher (Windows)" -ForegroundColor Cyan

# Check Docker Desktop is reachable
docker info | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Docker Desktop is not running. Please start Docker Desktop first and re-run this script."
}

$running = docker ps --filter "name=^/$ContainerName$" --format "{{.Names}}"
if (-not $running) {
    $exists = docker ps -a --filter "name=^/$ContainerName$" --format "{{.Names}}"
    if ($exists) {
        Write-Host "==> Starting existing container '$ContainerName'..."
        docker start $ContainerName | Out-Null
    } else {
        Write-Host ""
        Write-Host "No '$ContainerName' container found yet." -ForegroundColor Yellow
        Write-Host "On Windows, Discourse recommends cloning Discourse inside WSL2 and running:" -ForegroundColor Yellow
        Write-Host "  bash start-demo.sh" -ForegroundColor Green
        Write-Host "Or boot Discourse dev first (git clone https://github.com/discourse/discourse && bin/docker/boot_dev --init), then re-run:" -ForegroundColor Yellow
        Write-Host "  .\start-demo.ps1 -RestoreOnly" -ForegroundColor Green
        exit 1
    }
}

Write-Host "==> Copying ESN demo snapshot into $ContainerName..."
docker cp $BackupDump "${ContainerName}:/tmp/discourse_development.dump"
docker cp $BackupUploads "${ContainerName}:/tmp/uploads.tar.gz"

Write-Host "==> Restoring PostgreSQL database (discourse_development)..."
docker exec -u postgres $ContainerName bash -lc "psql -c `"SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = 'discourse_development' AND pid <> pg_backend_pid();`" >/dev/null 2>&1 || true; dropdb --if-exists discourse_development; createdb -O discourse discourse_development; pg_restore --no-owner --no-privileges -d discourse_development /tmp/discourse_development.dump || true"

Write-Host "==> Restoring uploaded ESN logos, 11 avatars, and embedded visuals..."
docker exec $ContainerName bash -lc "rm -rf /src/public/uploads && tar -xzf /tmp/uploads.tar.gz -C /src/public && chown -R discourse:discourse /src/public/uploads"

Write-Host "==> Running migrations and flushing Redis cache..."
docker exec -u discourse $ContainerName bash -lc "cd /src && bundle exec rails db:migrate && (redis-cli FLUSHALL >/dev/null 2>&1 || true)"

Write-Host ""
Write-Host "==> ESN General Assembly Discourse Demo restored successfully!" -ForegroundColor Green
Write-Host "    Open in browser:  http://localhost:3000"
Write-Host "    MailHog emails:   http://localhost:8025"
Write-Host "    Admin account:    admin@localhost.test / LocalAdmin123456!"
Write-Host "    Demo NB account:  nb_demo_belgium / EsnDemoPassword2026!"
Write-Host ""

if (-not $RestoreOnly) {
    Write-Host "Tip: If the Rails server is not already running inside $ContainerName, start it with:" -ForegroundColor Cyan
    Write-Host "  docker exec -it -u discourse $ContainerName bash -lc 'cd /src && bin/ember-cli -u'" -ForegroundColor White
}
