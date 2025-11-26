#!/bin/zsh

# NAS mount point and destination
NAS="/Volumes/disk1_part1"
DEST="$NAS/Photos/Mac_Library"

# Source: your Photos library on the Mac
SRC="$HOME/Pictures/Photos Library.photoslibrary"

# Bail if NAS isn't mounted
if [ ! -d "$DEST" ]; then
  echo "NAS not mounted at $DEST"
  exit 1
fi

# Bail if Photos library doesn't exist
if [ ! -d "$SRC" ]; then
  echo "Photos Library not found at $SRC"
  exit 1
fi

# IMPORTANT: Photos app should be CLOSED when this runs
echo "Syncing Photos Library to NAS..."
rsync -av --delete "$SRC" "$DEST/"

echo "Photos backup complete."
