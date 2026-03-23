# ==========================================
# BACKUP + ROTATION INTELLIGENTE
# ==========================================

# CONFIG
$PG_HOST = "localhost"
$PG_PORT = "5432"
$PG_USER = "postgres"
$PG_DB   = "ma_base"

$BASE_DIR = "/var/backups/postgresql"
$DAILY_DIR = "$BASE_DIR/daily"
$WEEKLY_DIR = "$BASE_DIR/weekly"
$MONTHLY_DIR = "$BASE_DIR/monthly"

$DATE = Get-Date
$DATE_STR = $DATE.ToString("yyyy-MM-dd_HH-mm")
$DAY_OF_WEEK = $DATE.DayOfWeek
$DAY_OF_MONTH = $DATE.Day

# Password (ou .pgpass recommandé)
$env:PGPASSWORD = "mot_de_passe_postgres"

# Création dossiers
$DAILY_DIR, $WEEKLY_DIR, $MONTHLY_DIR | ForEach-Object {
    if (!(Test-Path $_)) {
        New-Item -ItemType Directory -Path $_ -Force | Out-Null
    }
}

# ======================
# BACKUP DAILY
# ======================
$DAILY_FILE = "$DAILY_DIR/$PG_DB`_$DATE_STR.backup"

pg_dump `
  -h $PG_HOST `
  -p $PG_PORT `
  -U $PG_USER `
  -F c `
  -b `
  -f $DAILY_FILE `
  $PG_DB

if ($LASTEXITCODE -ne 0) {
    Write-Output " Backup échoué"
    exit 1
}

Write-Output " Backup daily OK"

# ======================
# BACKUP WEEKLY (Dimanche)
# ======================
if ($DAY_OF_WEEK -eq "Sunday") {
    $WEEKLY_FILE = "$WEEKLY_DIR/$PG_DB`_$DATE_STR.backup"
    Copy-Item $DAILY_FILE $WEEKLY_FILE
    Write-Output " Backup weekly créé"
}

# ======================
# BACKUP MONTHLY (1er jour)
# ======================
if ($DAY_OF_MONTH -eq 1) {
    $MONTHLY_FILE = "$MONTHLY_DIR/$PG_DB`_$DATE_STR.backup"
    Copy-Item $DAILY_FILE $MONTHLY_FILE
    Write-Output " Backup monthly créé"
}

# ======================
# PURGE AUTOMATIQUE
# ======================

#  DAILY : garder 7 jours
Get-ChildItem $DAILY_DIR -File | Where-Object {
    $_.LastWriteTime -lt (Get-Date).AddDays(-7)
} | Remove-Item -Force

#  WEEKLY : garder 4 semaines
Get-ChildItem $WEEKLY_DIR -File | Where-Object {
    $_.LastWriteTime -lt (Get-Date).AddDays(-28)
} | Remove-Item -Force

#  MONTHLY : garder 12 mois
Get-ChildItem $MONTHLY_DIR -File | Where-Object {
    $_.LastWriteTime -lt (Get-Date).AddMonths(-12)
} | Remove-Item -Force

Write-Output " Rotation + purge terminée"
