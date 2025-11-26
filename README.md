. Repo layout

home-nas-backup/
README.md
scripts/
• backup_docs_to_nas.sh
• backup_photos_to_nas.sh
launchd/
• com.terminal.nas-docs-sync.plist
• com.terminal.nas-photos-sync.plist (optional / reference)
router/
• setup-notes.md

2. Router side (GL.iNet / OpenWrt)

2.1 Find the USB disk

SSH into the router:

ssh root@192.168.8.1

List block devices:

block info

You should see something like:
	•	/dev/sdb1 — small EFI partition (ignore)
	•	/dev/sdb2 — main data partition (this is the one we use)

Assume /dev/sdb2 is the data partition.

2.2 Format the USB as ext4

WARNING: This wipes the USB partition.

umount /dev/sdb2
mkfs.ext4 -F /dev/sdb2

Unplug and replug the USB drive, then confirm:

block info | grep sdb2

You want TYPE=“ext4” and MOUNT=”/tmp/mountd/disk1_part1”.

2.3 Configure Samba share in GL.iNet UI

In GL.iNet web UI:
	1.	Applications → Network Storage → File Services
	2.	Enable Samba
	3.	Go to Shared Folders
	4.	Add share with path /disk1_part1 (not /disk1_part1/lost+found)
	5.	Protocol: Samba
	6.	Add your user as Read-Write user
	7.	Save / Apply

Result: router exposes share disk1_part1 rooted at /disk1_part1.

3. Folder structure on the NAS

disk1_part1/
Docs/
Mac/
01_Identity
02_School
03_Money
04_Work
90_Personal
99_Archive
Photos/
Mac_Library/
Phone_Exports/
lost+found/  (ext4 system dir, ignore)

Create this over SSH on the router:

ssh root@192.168.8.1

cd /tmp/mountd/disk1_part1

mkdir -p Docs/Mac/01_Identity
mkdir -p Docs/Mac/02_School
mkdir -p Docs/Mac/03_Money
mkdir -p Docs/Mac/04_Work
mkdir -p Docs/Mac/90_Personal
mkdir -p Docs/Mac/99_Archive

mkdir -p Photos/Mac_Library
mkdir -p Photos/Phone_Exports

exit

4. SSH quality-of-life (Mac ↔ router)

On the Mac:

ssh-keygen -t ed25519 -C “mac-to-zero”

(accept default path ~/.ssh/id_ed25519, passphrase optional)

Show public key:

cat ~/.ssh/id_ed25519.pub

Copy the whole line (must start with ssh-ed25519).

On the router:

ssh root@192.168.8.1

mkdir -p /etc/dropbear
vi /etc/dropbear/authorized_keys

In vi:
	•	press i
	•	paste the public key line
	•	press Esc
	•	type :wq and Enter

Then:

chmod 600 /etc/dropbear/authorized_keys
/etc/init.d/dropbear restart 2>/dev/null || true
exit

On the Mac:

nano ~/.ssh/config

Add:

Host zero
HostName 192.168.8.1
User root
IdentityFile ~/.ssh/id_ed25519
IdentitiesOnly yes

Now:

ssh zero

drops you straight into root@Zero without password (assuming key is correct).

Optional alias:

echo ‘alias zero=“ssh zero”’ >> ~/.zshrc
source ~/.zshrc

5. macOS central docs folder

On the Mac:

mkdir -p ~/Central_NAS/Docs
mkdir -p ~/Central_NAS/Docs/01_Identity
mkdir -p ~/Central_NAS/Docs/02_School
mkdir -p ~/Central_NAS/Docs/03_Money
mkdir -p ~/Central_NAS/Docs/04_Work
mkdir -p ~/Central_NAS/Docs/90_Personal
mkdir -p ~/Central_NAS/Docs/99_Archive

You save / move files into ~/Central_NAS/Docs/....
Script mirrors that into disk1_part1/Docs/Mac on the NAS.

6. Mounting the NAS on macOS

In Finder:
	•	Go → Connect to Server…
	•	Server: smb://192.168.8.1/disk1_part1
	•	Connect as your NAS user

On disk it appears as /Volumes/disk1_part1.

7. Docs backup script

Script path in repo: scripts/backup_docs_to_nas.sh
On Mac: ~/backup_docs_to_nas.sh

Contents:

#!/bin/zsh

NAS=”/Volumes/disk1_part1”
SRC=”$HOME/Central_NAS/Docs”
DEST=”$NAS/Docs/Mac”

if [ ! -d “$DEST” ]; then
echo “NAS not mounted at $DEST”
exit 1
fi

rsync -av “$SRC/” “$DEST/”

echo “Docs backup complete.”

Install:

cp scripts/backup_docs_to_nas.sh ~/
chmod +x ~/backup_docs_to_nas.sh

Manual run:

~/backup_docs_to_nas.sh

8. Photos backup script (manual)

Script path in repo: scripts/backup_photos_to_nas.sh
On Mac: ~/backup_photos_to_nas.sh

Default library path: ~/Pictures/Photos Library.photoslibrary

Script contents:

#!/bin/zsh

NAS=”/Volumes/disk1_part1”
DEST=”$NAS/Photos/Mac_Library”
SRC=”$HOME/Pictures/Photos Library.photoslibrary”

if [ ! -d “$DEST” ]; then
echo “NAS not mounted at $DEST”
exit 1
fi

if [ ! -d “$SRC” ]; then
echo “Photos Library not found at $SRC”
exit 1
fi

echo “Syncing Photos Library to NAS…”
rsync -av –delete “$SRC” “$DEST/”
echo “Photos backup complete.”

Use:
	1.	Mount NAS
	2.	Quit Photos app
	3.	Run ~/backup_photos_to_nas.sh

9. LaunchAgent for docs (auto every 24h)

Example plist: launchd/com.terminal.nas-docs-sync.plist

Label: com.terminal.nas-docs-sync
Program: /Users/terminal/backup_docs_to_nas.sh
StartInterval: 86400 (seconds)
RunAtLoad: true
Logs: ~/Library/Logs/nas-docs-sync.log and .err

Install:

mkdir -p ~/Library/LaunchAgents
cp launchd/com.terminal.nas-docs-sync.plist ~/Library/LaunchAgents/
launchctl load  ~/Library/LaunchAgents/com.terminal.nas-docs-sync.plist
launchctl start com.terminal.nas-docs-sync

Check logs:

tail -n 20 ~/Library/Logs/nas-docs-sync.log
tail -n 20 ~/Library/Logs/nas-docs-sync.err

10. Daily usage

Docs:
	•	Save files into ~/Central_NAS/Docs/...
	•	Keep NAS mounted
	•	LaunchAgent syncs every 24h

Photos:
	•	Occasionally mount NAS
	•	Quit Photos
	•	Run ~/backup_photos_to_nas.sh

11. Safety notes
	•	lost+found is ext4’s own folder. Ignore it.
	•	rsync --delete makes NAS copy match Mac copy (including deletions).
	•	For real redundancy, periodically clone the NAS drive to a second disk.

⸻

