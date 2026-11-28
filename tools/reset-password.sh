#!/bin/bash
# reset-password.sh <account> <newpassword> — set a realm account's password.
# No password-change endpoint exists upstream; this updates the xsha1 hash in PG directly.
# (xsha1.py is the vendored Battle.net broken-SHA1, validated bit-for-bit against realmd.)
set -euo pipefail
NAME="$1"; PW="$2"
HASH=$(python3 "$(dirname "$0")/xsha1.py" "$PW")
docker exec deploy-postgres-1 psql -U realmd -d realmd -c \
  "UPDATE accounts SET pwhash=decode('$HASH','hex') WHERE lower(name)=lower('$NAME');"
echo "done — $NAME now logs in with: $PW"
