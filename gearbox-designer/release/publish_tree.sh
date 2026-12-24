#!/bin/bash
# publish_tree.sh : builds what the new repository will hold and commits it. It pushes nothing.
#
#   bash release/publish_tree.sh <empty folder> <word list>
#
# <empty folder>  gets the files of the last commit of this repository and a history of its own
#                 with ONE commit. Nothing of an earlier history comes along.
# <word list>     a text file that is not in the repository, one expression (Python, any case)
#                 in each line, # for a remark: the words no published file may hold.
#
# Left out are legacy/, working notes, the notes on publishing, this script and its checker.
# release/check_tree.py opens every file, also .mat, .png and .slx, and looks for the words, for
# personal folders, e-mail addresses, other repositories of the account, files of the standards
# and books and the licence number of MATLAB. The environment can give:
#   SOURCES   the folder of the standards and books (default: uygulama-kaynaklar on the desktop)
#   LICENCE   the licence number (default: MATLAB is asked for it). LICENCE=none leaves this check
#             out, for a trial
# Exit code 0: ready. 1: a check failed, nothing was committed. 2: it could not start.

NAME=turboprop-gearbox-designer
ADDRESS=https://github.com/tanboga20/$NAME
WHO='Hamit Tanboğa'; MAIL=tanboga20@itu.edu.tr
LEFT_OUT='^(legacy/|\.superpowers/|\.claude/|docs/(?!(screenshots|images|en|tr)/|README\.md$)|surum_|release/(publish_tree\.sh|check_tree\.py|DEPO-SAYFASI\.md)$)'
LEFTOVERS='(^|/)(care1|logs[^/]*|out|results|run-[0-9]+|items\.log)(/|$)|\.(asv|log|bak|tmp|slxc|autosave)$'
KINDS='(^|/)(LICENSE|\.gitignore|\.gitattributes)$|\.(m|csv|md|txt|json|svg|html|css|js|png|gif|cff|sh|mat|slx|dxf|vbs|py|cmd|yml)$'
TEXTS='^(README|README\.tr|CHANGELOG|CONTRIBUTING|SECURITY)\.md$|^\.github/PULL_REQUEST_TEMPLATE\.md$|^docs/|^manual/|^tests/fixtures/|^release/SURUM-NOTU\.md$'
SOURCES=${SOURCES:-$HOME/Desktop/uygulama-kaynaklar}

stop() { echo "STOP: $1"; exit "${2:-2}"; }
HERE=$(cd "$(dirname "$0")/.." && pwd) || exit 2
TO=$1; WORDS=$2
[ $# = 2 ] && [ -f "$WORDS" ] || stop "usage: publish_tree.sh <empty folder> <word list>"
WORDS=$(cd "$(dirname "$WORDS")" && pwd)/$(basename "$WORDS")
mkdir -p "$TO" && TO=$(cd "$TO" && pwd) || stop "the folder $1 cannot be made"
[ -z "$(ls -A "$TO")" ] || stop "$TO is not empty"
git -C "$TO" rev-parse --git-dir > /dev/null 2>&1 && stop "$TO lies in another repository"
[ -z "$(git -C "$HERE" status --porcelain 2>/dev/null)" ] || stop "commit the changes of $HERE first: only the last commit is published"

if [ -z "$LICENCE" ]; then
  matlab=$(command -v matlab || ls -d /c/Program\ Files/MATLAB/R2023b/bin/matlab.exe 2>/dev/null)
  [ -n "$matlab" ] && LICENCE=$("$matlab" -batch "disp(license)" 2>/dev/null | grep -oE '[0-9]{5,}' | head -1)
  [ -n "$LICENCE" ] || stop "MATLAB gave no licence number to look for. Start with LICENCE=<number> before the command"
fi

# the files of the last commit, in a repository without a history
cd "$TO" || exit 2
git -c init.templateDir= init -q -b main . || stop "git init failed"
git config core.autocrlf false; git config core.longpaths true; git config core.quotepath off
git config user.name "$WHO"; git config user.email "$MAIL"
git -C "$HERE" -c core.autocrlf=false archive HEAD | tar -xf - || stop "the files of the app could not be copied"
git add -A -f
git ls-files | LC_ALL=C.UTF-8 grep -P "$LEFT_OUT" | tr '\n' '\0' | xargs -0 -r git rm -q -f --
FILES=$(git ls-files)

# the checks: every fault is printed, then the script stops
BAD=0
fault() { [ -n "$2" ] || return 0; BAD=1; echo "FAULT, $1:"; echo "$2" | cut -c1-160 | head -20; }
for f in README.md README.tr.md LICENSE CHANGELOG.md CONTRIBUTING.md SECURITY.md CITATION.cff docs/README.md .github/workflows/tests.yml; do
  echo "$FILES" | grep -qxF "$f" || fault "missing" "$f"
done
fault "left over from tests or runs" "$(echo "$FILES" | grep -E "$LEFTOVERS")"
fault "a kind of file the app does not have" "$(echo "$FILES" | grep -vE "$KINDS")"
fault "a note that is no text of the app" "$(echo "$FILES" | grep '\.md$' | grep -vE "$TEXTS")"
fault "a script docs/en/development.md does not name" "$(echo "$FILES" | grep -E '^(make|update|build)_[^/]*\.m$' | while read -r f; do grep -qF "\`$f\`" docs/en/development.md || echo "$f"; done)"
export NAME LICENCE
SOURCES=$(cygpath -m "$SOURCES" 2>/dev/null || echo "$SOURCES") python "$HERE/release/check_tree.py" "$TO" "$WORDS" || BAD=1
[ $BAD = 0 ] || stop "nothing was committed" 1

v=$(sed -n "s/^v = '\([^']*\)'.*/\1/p" +gbd/version.m | head -1)
git commit -q -m "Gearbox Designer $v" || stop "the commit failed"
git remote add origin "$ADDRESS.git"

[ "$(git rev-list --all --count)" = 1 ] || stop "there is more than one commit" 1
echo "at the top level ($(git ls-files | wc -l) files in all):"; echo "$FILES" | cut -d/ -f1 | sort -u | tr '\n' ' '; echo
echo "one commit, not pushed: $(git log -1 --format='%h %an <%ae> / %cn <%ce>: %s')"
git status --short | head -5
echo "Look at it, then publish it with: git -C \"$(cygpath -m "$TO" 2>/dev/null || echo "$TO")\" push -u origin main"
