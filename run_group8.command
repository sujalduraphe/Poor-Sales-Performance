#!/bin/bash
export PATH="/usr/local/bin:/opt/homebrew/bin:/Applications/Docker.app/Contents/Resources/bin:$HOME/.docker/bin:$PATH"
cd "$(dirname "$0")"
SPOOL_FILE="05_Sujal_Duraphe_Team_8_Spool_File.txt"
C=$(docker ps --format '{{.Names}} {{.Image}}' | grep -i -E 'oracle|free|xe' | head -1 | awk '{print $1}')
if [ -z "$C" ]; then echo "No running Oracle container found. Start it in Docker Desktop."; exit 1; fi
echo "Using container: $C"
tar -cf - database | docker exec -i "$C" bash -c "rm -rf /tmp/g8 && mkdir -p /tmp/g8 && cd /tmp/g8 && tar -xf -"
docker exec -i "$C" bash -lc 'cd /tmp/g8 && for f in database/*.sql; do echo "@$f"; done | sqlplus / as sysdba'
docker cp "$C":/tmp/g8/$SPOOL_FILE ./$SPOOL_FILE
echo "Finished. Spool: $(pwd)/$SPOOL_FILE"
