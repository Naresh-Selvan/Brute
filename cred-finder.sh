#!/bin/bash
# cred-finder.sh
# Discovery-only credential hunter for a Debian VM you own/control.
# Searches a wide set of locations/patterns for hardcoded passwords
# (GRUB or otherwise). Prints what it finds. Does NOT attempt to
# authenticate, escalate privileges, or use any discovered credential.

echo "=== Credential Discovery (read-only, no auth attempts) ==="
echo "Run with sudo for full filesystem read access."
echo

# Single combined regex instead of looping grep per-keyword per-file
PATTERN='password_pbkdf2|password|passwd|pwd|secret|GRUB_PASSWORD|root:'

# Priority locations. Use nullglob so unmatched wildcards vanish
# instead of being treated as a literal "*" path.
shopt -s nullglob
PRIORITY_PATHS=(
    /boot/grub/grub.cfg
    /etc/grub.d
    /etc/default/grub
    /etc/cron.d
    /etc/cron.daily
    /etc/cron.hourly
    /var/spool/cron
    /root/.bash_history
    /home/*/.bash_history
    /home/*/.bashrc
    /home/*/.profile
    /opt
    /usr/local/bin
    /var/log
)
shopt -u nullglob

echo "--- Priority locations ---"
for expanded in "${PRIORITY_PATHS[@]}"; do
    [ -e "$expanded" ] || continue
    if [ -d "$expanded" ]; then
        # -print0 / read -d '' avoids word-splitting on filenames with spaces
        find "$expanded" -type f -print0 2>/dev/null | \
        while IFS= read -r -d '' f; do
            match=$(grep -inIE "$PATTERN" "$f" 2>/dev/null)
            if [ -n "$match" ]; then
                echo "[+] $f"
                echo "$match" | sed 's/^/      /'
            fi
        done
    else
        match=$(grep -inIE "$PATTERN" "$expanded" 2>/dev/null)
        if [ -n "$match" ]; then
            echo "[+] $expanded"
            echo "$match" | sed 's/^/      /'
        fi
    fi
done

echo
echo "--- Broader filesystem sweep (scripts, configs, notes) ---"
# Prune virtual filesystems, runtime dirs, external mounts, and container
# overlay filesystems to avoid hangs and wasted time on irrelevant data.
# Also log any paths we couldn't read due to permissions, separately,
# so you know what to re-check with sudo/root access.
: > /tmp/cred-finder-denied.log
find / \( -path /proc -o -path /sys -o -path /dev -o -path /run \
    -o -path /mnt -o -path /media -o -path /var/lib/docker \) -prune -o \
    -type f \( -iname "*.sh" -o -iname "*.cfg" -o -iname "*.conf" \
    -o -iname "*.txt" -o -iname "*grub*" -o -iname "*.bak" \
    -o -iname "*.env" \) -print0 2>/tmp/cred-finder-denied.log | \
xargs -0 grep -inIEH "$PATTERN" 2>>/tmp/cred-finder-denied.log | \
awk '
{
    # Split only on the first colon, so filenames containing ":" in
    # their own name do not break the file/line grouping.
    idx = index($0, ":")
    file = substr($0, 1, idx - 1)
    rest = substr($0, idx + 1)
    if (file != current_file) {
        current_file = file
        print "[+] " file
    }
    print "      " rest
}'

if [ -s /tmp/cred-finder-denied.log ]; then
    denied_count=$(grep -c "Permission denied" /tmp/cred-finder-denied.log 2>/dev/null || echo 0)
    if [ "$denied_count" -gt 0 ]; then
        echo
        echo "[!] $denied_count path(s) skipped due to permission errors."
        echo "    Run with sudo to check these locations too. See:"
        echo "    /tmp/cred-finder-denied.log"
    fi
fi

echo
echo "=== Done. Review the matches above manually. ==="
echo "Note: hashed values (e.g. password_pbkdf2 ... grub.pbkdf2.sha512...) are"
echo "NOT plaintext passwords — this script does not crack hashes."