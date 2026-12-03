## Imported by every solution. Re-exports the commonly used stdlib modules and
## provides `solve`, which runs the parts against `input.in` next to the
## solution file and checks the answers against `input.refout`.
##
##   import aoc
##
##   proc partOne(input: string): auto = 0
##   proc partTwo(input: string): auto = 0
##
##   solve "Puzzle Title", partOne, partTwo

import std/[algorithm, deques, heapqueue, math, options, sequtils, sets,
            strformat, strscans, strutils, sugar, tables]
export algorithm, deques, heapqueue, math, options, sequtils, sets,
       strformat, strscans, strutils, sugar, tables

import std/[os, monotimes, times, json]
import aoc/[term, ocr]
export ocr

type
  Answer* = object
    text*: string ## what gets compared with input.refout and uploaded
    art*: string  ## extra multi-line output to print (e.g. OCR art)
  Part* = proc (input: string): Answer

proc toAnswer*(o: Ocr): Answer = Answer(text: $o, art: o.art)
proc toAnswer*[T](x: T): Answer = Answer(text: $x)

proc toPart*[T](p: proc (input: string): T {.nimcall.}): Part =
  result = proc (input: string): Answer = toAnswer(p(input))

proc normalizeInput*(s: string): string =
  result = s.replace("\r", "")
  if result.endsWith("\n"): result.setLen(result.len - 1)

proc indent(s: string, n: int): string =
  s.splitLines.mapIt(spaces(n) & it).join("\n")

proc runSolution*(title, sourceFile: string, parts: openArray[Part]) =
  let dir = sourceFile.parentDir
  let day = try: dir.lastPathPart.replace("Day", "").parseInt except ValueError: 0
  let inputFile = dir / "input.in"
  let refoutFile = dir / "input.refout"
  const ind = "    "

  writeLine(cWhite, &"{ind}Day {day}: {title}")
  if not fileExists(inputFile):
    writeLine(cRed, &"{ind}  missing {inputFile} (run `./aoc update <year>/<day>`)")
    quit 1

  let input = normalizeInput(readFile(inputFile))
  let refout = if fileExists(refoutFile): readFile(refoutFile).replace("\r", "").splitLines else: @[]

  var answers, errors: seq[string]
  for i, part in parts:
    let start = getMonoTime()
    let answer = part(input)
    let ms = (getMonoTime() - start).inNanoseconds.float / 1e6

    if answer.art != "":
      echo "\n" & answer.art.indent(10)
    answers.add answer.text

    let (statusColor, status) =
      if i >= refout.len or refout[i] == "": (cCyan, "?")
      elif refout[i] == answer.text: (cDarkGreen, "✓")
      else:
        errors.add &"Day {day}: In line {i + 1} expected '{refout[i]}' but found '{answer.text}'"
        (cRed, "X")

    write(statusColor, &"{ind}  {status}")
    stdout.write &" {answer.text} "
    writeLine(if ms > 1000: cRed elif ms > 500: cYellow else: cDarkGreen, &"({ms:.3f} ms)")

  # The `aoc` CLI asks for a machine readable report (for `upload` and error summaries).
  let report = getEnv("AOC_REPORT")
  if report != "":
    writeFile(report, $(%*{"title": title, "answers": answers, "errors": errors}))
  elif errors.len > 0:
    writeLine(cRed, "\n" & errors.join("\n"))

  if errors.len > 0: quit 1

template solve*(title: string, p1: typed) =
  runSolution(title, instantiationInfo(fullPaths = true).filename, [toPart(p1)])

template solve*(title: string, p1, p2: typed) =
  runSolution(title, instantiationInfo(fullPaths = true).filename, [toPart(p1), toPart(p2)])
