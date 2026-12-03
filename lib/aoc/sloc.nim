## Bar chart of solution sizes (lines of code per day).

import std/[strutils, sequtils, unicode]
import term

proc showSlocChart*(year: int, slocs: seq[(int, int)]) =
  if slocs.len < 2: return
  let chars = "█▁▂▃▄▅▆▇".toRunes
  let values = slocs.mapIt(it[1])
  echo "  ", year, " in code lines                           total: ", values.foldl(a + b),
       " max: ", values.max, " min: ", values.min
  echo ""

  var columns: seq[seq[(string, Color)]]
  var prev = -1
  for (day, sloc) in slocs:
    var col: seq[(string, Color)]
    var h = sloc div 2
    let color = if sloc > 200: cRed elif sloc > 100: cYellow else: cDarkGray
    if abs(prev - sloc) > 20 or (prev < 100 and sloc < 100):
      col.add ($sloc, cWhite)
    prev = sloc
    if h mod chars.len != 0:
      let ch = $chars[h mod chars.len]
      col.add (ch & ch, color)
      h -= h mod chars.len
    while h >= 0:
      let ch = $chars[0]
      col.add (ch & ch, color)
      h -= chars.len
    col.add (align($day, 2), cWhite)
    columns.add col.mapIt((spaces(max(0, 3 - it[0].runeLen)) & it[0], it[1]))

  let height = columns.mapIt(it.len).max
  for irow in countdown(height - 1, 0):
    for col in columns:
      # col is listed top to bottom; row 0 is the bottom one
      let idx = col.len - irow - 1
      if irow < col.len:
        write(col[idx][1], col[idx][0])
      else:
        stdout.write spaces(3)
    echo ""
  echo ""
