#!/bin/bash
# release_notes.sh : the text of the release page, with the size and the SHA-256 of every file.
#
#   bash release/release_notes.sh <folder of the packages> > notes.md
#
# <folder of the packages>  what make_release has written: the files and SHA256SUMS.txt. Every
#                           file is measured again; one that differs from the list, or that the
#                           list does not name, stops the script.
# The text is release/SURUM-NOTU.md. The version takes the place of … in the names of the files,
# and a table of the files stands at its end. Nothing is sent anywhere.

stop() { echo "STOP: $1" >&2; exit 1; }
HERE=$(cd "$(dirname "$0")/.." && pwd) || exit 1
[ -f "$1/SHA256SUMS.txt" ] || stop "usage: release_notes.sh <folder with SHA256SUMS.txt>"
v=$(sed -n "s/^v = '\([^']*\)'.*/\1/p" "$HERE/+gbd/version.m" | head -1)
[ -n "$v" ] || stop "+gbd/version.m gives no version"
cd "$1" || exit 1
tr -d '\r' < SHA256SUMS.txt | sha256sum -c --quiet - >&2 || stop "a file is not the one SHA256SUMS.txt names"
for f in *; do
  [ "$f" = SHA256SUMS.txt ] || [ ! -f "$f" ] || grep -qF "  $f" SHA256SUMS.txt || stop "SHA256SUMS.txt does not name $f"
done
tr -d '\r' < SHA256SUMS.txt | cut -c67- | grep -v -- "-$v[-.]" | grep . >&2 && stop "a file has another version than $v"

tr -d '\r' < "$HERE/release/SURUM-NOTU.md" | sed "s/\(GearboxDesigner\|Kullanim_Kilavuzu\|User_Manual\)-…/\1-$v/g"
printf '\n## Dosyalar · Files\n\n| Dosya · File | Boyut · Size | SHA-256 |\n| --- | --- | --- |\n'
tr -d '\r' < SHA256SUMS.txt | while read -r sum name; do
  [ -n "$name" ] && printf '| `%s` | %s MB | `%s` |\n' "$name" "$(stat -c %s "$name" | awk '{ printf "%.1f", $1 / 1e6 }')" "$sum"
done
