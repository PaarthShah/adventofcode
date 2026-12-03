## Recognizes the letter-art answers some puzzles produce.
##
##   proc partTwo(input: string): auto =
##     result = ocr(screen)   # `screen` is a multi-line string of '#' and '.'/' '
##
## The runner prints the art and compares the recognized letters with input.refout.

import std/[strutils, sequtils]

type Ocr* = distinct string

proc ocr*(art: string): Ocr = Ocr(art)
proc art*(o: Ocr): string = string(o)

const smallAlphabet = """
A    B    C    E    F    G    H    I    J    K    L    O    P    R    S    U    Y    Z
 ##  ###   ##  #### ####  ##  #  #  ###   ## #  # #     ##  ###  ###   ### #  # #   #####
#  # #  # #  # #    #    #  # #  #   #     # # #  #    #  # #  # #  # #    #  # #   #   #
#  # ###  #    ###  ###  #    ####   #     # ##   #    #  # #  # #  # #    #  #  # #   #
#### #  # #    #    #    # ## #  #   #     # # #  #    #  # ###  ###   ##  #  #   #   #
#  # #  # #  # #    #    #  # #  #   #  #  # # #  #    #  # #    # #     # #  #   #  #
#  # ###   ##  #### #     ### #  #  ###  ##  #  # ####  ##  #    #  # ###   ##    #  #### """.splitLines

const largeAlphabet = """
A       B       C       E       F       G       H       J       K       L       N       P       R       X       Z
  ##    #####    ####   ######  ######   ####   #    #     ###  #    #  #       #    #  #####   #####   #    #  ######
 #  #   #    #  #    #  #       #       #    #  #    #      #   #   #   #       ##   #  #    #  #    #  #    #       #
#    #  #    #  #       #       #       #       #    #      #   #  #    #       ##   #  #    #  #    #   #  #        #
#    #  #    #  #       #       #       #       #    #      #   # #     #       # #  #  #    #  #    #   #  #       #
#    #  #####   #       #####   #####   #       ######      #   ##      #       # #  #  #####   #####     ##       #
######  #    #  #       #       #       #  ###  #    #      #   ##      #       #  # #  #       #  #      ##      #
#    #  #    #  #       #       #       #    #  #    #      #   # #     #       #  # #  #       #   #    #  #    #
#    #  #    #  #       #       #       #    #  #    #  #   #   #  #    #       #   ##  #       #   #    #  #   #
#    #  #    #  #    #  #       #       #   ##  #    #  #   #   #   #   #       #   ##  #       #    #  #    #  #
#    #  #####    ####   ######  #        ### #  #    #   ###    #    #  ######  #    #  #       #    #  #    #  ######  """.splitLines

proc isBlank(ch: char): bool = ch in {' ', '.'}

proc rect(lines: openArray[string], col0, row0, cols, rows: int): seq[string] =
  for row in row0 ..< row0 + rows:
    var s = ""
    for col in col0 ..< col0 + cols:
      s.add(if row < lines.len and col < lines[row].len: lines[row][col] else: ' ')
    result.add s

proc `$`*(o: Ocr): string =
  var lines = string(o).splitLines.mapIt(it.replace('.', ' '))
  while lines.len > 0 and lines[0].strip == "": lines.delete(0)
  var i = 0
  while i < lines.len and lines[i].strip != "": inc i
  lines.setLen(i)
  if lines.len == 0: return ""

  let width = lines.mapIt(it.len).max
  lines = rect(lines, 0, 0, width, lines.len)
  while lines[0].len > 0 and lines.allIt(it[0] == ' '):
    lines = lines.mapIt(it[1..^1])
  while lines[0].len > 0 and lines.allIt(it[^1] == ' '):
    lines = lines.mapIt(it[0..^2])

  let (alphabet, charWidth, charHeight) =
    if lines.len == smallAlphabet.len - 1: (smallAlphabet, 5, 6)
    elif lines.len == largeAlphabet.len - 1: (largeAlphabet, 8, 10)
    else: raise newException(ValueError, "Could not find alphabet for " & $lines.len & " rows")

  var col = 0
  while col < lines[0].len:
    let letter = rect(lines, col, 0, charWidth, charHeight)
    var found = false
    var icol = 0
    while icol < alphabet[0].len:
      let pattern = rect(alphabet, icol, 1, charWidth, charHeight)
      var same = true
      for r in 0 ..< charHeight:
        for c in 0 ..< charWidth:
          if letter[r][c].isBlank != pattern[r][c].isBlank: same = false
      if same:
        result.add alphabet[0][icol]
        found = true
        break
      icol += charWidth
    if not found:
      raise newException(ValueError, "Unrecognized letter:\n" & letter.join("\n"))
    col += charWidth
