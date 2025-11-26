#!/bin/zsh

NAS="/Volumes/disk1_part1"
SRC="$HOME/Central_NAS/Docs"
DEST="$NAS/Docs/Mac"

# bail if NAS isn't mounted
if [ ! -d "$DEST" ]; then
  echo "NAS not mounted at $DEST"
  exit 1
fi

# Sync local central docs into NAS Docs/Mac
# The trailing / on "$SRC/" is important.
rsync -av "$SRC/" "$DEST/"

echo "Docs backup complete."
