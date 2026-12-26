#!/bin/bash
# log.txt of a machine that was stopped before makine.m wrote it: the texts of its MATLABs so far, the classes that had
# not ended, and the total of the classes that had. The stop itself counts as one failure.
cat log[0-9].txt 2>/dev/null
awk 'function over() { if (r != "") left = left " " r; r = "" }
  { sub(/\r$/, "") }
  FNR == 1 { over() }
  /^Running [A-Za-z0-9_]+$/ { r = $2 }
  /^@@ [A-Za-z0-9_]+: passed [0-9]+ failed [0-9]+ incomplete [0-9]+/ { p += $4; f += $6; i += $8; r = "" }
  END { over()
    print "@@ failed: the machine did not come to its end" (left == "" ? "" : "; begun and not finished:" left)
    print "@@ total: passed " p + 0 " failed " f + 1 " incomplete " i + 0 }' log[0-9].txt /dev/null 2>/dev/null
