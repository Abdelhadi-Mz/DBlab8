
set -e

# --------- Variables (noms changés)
DB_SRC_NAME="${DB_SRC_NAME:-universite_dev}"
DB_RESTORE_NAME="${DB_RESTORE_NAME:-universite_test}"

MYSQL_LOGIN_USER="${MYSQL_LOGIN_USER:-root}"
MYSQL_LOGIN_HOST="${MYSQL_LOGIN_HOST:-localhost}"
MYSQL_SECRET="${MYSQL_SECRET:-}"   # changé (au lieu de MYSQL_PWD)

OUT_DIR="${OUT_DIR:-./lab8_backups}"
FULL_DUMP_FILE="${FULL_DUMP_FILE:-$OUT_DIR/universite_dump_full.sql}"      # changé
SCHEMA_DUMP_FILE="${SCHEMA_DUMP_FILE:-$OUT_DIR/universite_dump_schema.sql}"# changé
DATA_DUMP_FILE="${DATA_DUMP_FILE:-$OUT_DIR/universite_dump_data.sql}"      # changé

mkdir -p "$OUT_DIR"

if [ -z "$MYSQL_SECRET" ]; then
  echo "ERROR: MYSQL_SECRET is not set."
  echo "Example: export MYSQL_SECRET='your_password'"
  exit 1
fi

echo "==> 1) Full backup of $DB_SRC_NAME -> $FULL_DUMP_FILE"
mysqldump -u "$MYSQL_LOGIN_USER" -h "$MYSQL_LOGIN_HOST" -p"$MYSQL_SECRET" \
  --routines --triggers --events \
  --single-transaction \
  "$DB_SRC_NAME" > "$FULL_DUMP_FILE"

echo "==> 2) Schema-only backup -> $SCHEMA_DUMP_FILE"
mysqldump -u "$MYSQL_LOGIN_USER" -h "$MYSQL_LOGIN_HOST" -p"$MYSQL_SECRET" \
  --no-data \
  "$DB_SRC_NAME" > "$SCHEMA_DUMP_FILE"

echo "==> 3) Data-only backup -> $DATA_DUMP_FILE"
mysqldump -u "$MYSQL_LOGIN_USER" -h "$MYSQL_LOGIN_HOST" -p"$MYSQL_SECRET" \
  --no-create-info \
  "$DB_SRC_NAME" > "$DATA_DUMP_FILE"

echo "==> 4) Create restore database: $DB_RESTORE_NAME (if not exists)"
mysql -u "$MYSQL_LOGIN_USER" -h "$MYSQL_LOGIN_HOST" -p"$MYSQL_SECRET" -e \
  "CREATE DATABASE IF NOT EXISTS ${DB_RESTORE_NAME} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

echo "==> 5) Restore full dump into $DB_RESTORE_NAME"
mysql -u "$MYSQL_LOGIN_USER" -h "$MYSQL_LOGIN_HOST" -p"$MYSQL_SECRET" \
  "$DB_RESTORE_NAME" < "$FULL_DUMP_FILE"

echo "==> 6) Verify tables + count (ETUDIANT)"
mysql -u "$MYSQL_LOGIN_USER" -h "$MYSQL_LOGIN_HOST" -p"$MYSQL_SECRET" -e \
  "USE ${DB_RESTORE_NAME}; SHOW TABLES; SELECT COUNT(*) AS nb_etudiants FROM ETUDIANT;"


echo "==> 7) Analyze & Optimize (INSCRIPTION) in restored DB"
mysql -u "$MYSQL_LOGIN_USER" -h "$MYSQL_LOGIN_HOST" -p"$MYSQL_SECRET" -e \
  "USE ${DB_RESTORE_NAME}; ANALYZE TABLE INSCRIPTION; OPTIMIZE TABLE INSCRIPTION;"

echo "==> DONE."
echo "Full dump   : $FULL_DUMP_FILE"
echo "Schema dump : $SCHEMA_DUMP_FILE"
echo "Data dump   : $DATA_DUMP_FILE"
