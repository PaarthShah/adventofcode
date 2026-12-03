## The `aoc` command line tool. Use it via the `./aoc` wrapper script in the repo root.

import std/[os, osproc, strutils, strformat, strscans, times, json, algorithm, sequtils]
import aoc/[term, sloc]
import updater

type Solution = object
  year, day: int

proc dir(s: Solution): string = dayDir(s.year, s.day)
proc source(s: Solution): string = s.dir / "solution.nim"
proc binary(s: Solution): string = "build" / "bin" / &"{s.year}_{s.day:02}"

proc allSolutions(): seq[Solution] =
  for kind, y in walkDir(".", relative = true):
    if kind != pcDir or y.len != 4 or not y.allCharsInSet(Digits): continue
    for kind, d in walkDir(y, relative = true):
      var day: int
      if kind == pcDir and scanf(d, "Day$i$.", day) and fileExists(y / d / "solution.nim"):
        result.add Solution(year: y.parseInt, day: day)
  result.sort(proc (a, b: Solution): int = cmp((a.year, a.day), (b.year, b.day)))

proc sloc(s: Solution): int = readFile(s.source).count('\n')

# ------------------------------------------------------------------ building

proc newestSource(s: Solution): Time =
  var files = @["config.nims"]
  for f in walkDirRec("lib"):
    if f.endsWith(".nim"): files.add f
  for f in walkDirRec(s.dir):
    if f.endsWith(".nim"): files.add f
  files.mapIt(getLastModificationTime(it)).max

proc build(s: Solution): bool =
  if fileExists(s.binary) and getLastModificationTime(s.binary) >= newestSource(s):
    return true
  createDir("build" / "bin")
  var args = @["nim", "c", "-d:release", "--hints:off",
               "--nimcache:" & ("build" / "nimcache" / s.binary.lastPathPart),
               "-o:" & s.binary]
  args.add getEnv("AOC_NIMFLAGS").splitWhitespace # e.g. AOC_NIMFLAGS="-d:danger"
  args.add s.source
  let (output, code) = execCmdEx(args.quoteShellCommand)
  if code != 0:
    writeLine(cRed, &"    Day {s.day}: compilation failed")
    echo output
  code == 0

# ------------------------------------------------------------------ running

type RunResult = object
  answers, errors: seq[string]

proc run(s: Solution): RunResult =
  if not build(s):
    result.errors.add &"{s.year} Day {s.day}: compilation failed"
    return
  let report = getTempDir() / &"aoc-report-{getCurrentProcessId()}.json"
  removeFile(report)
  putEnv("AOC_REPORT", report)
  let p = startProcess(s.binary, options = {poParentStreams})
  let code = p.waitForExit
  p.close
  delEnv("AOC_REPORT")
  if fileExists(report):
    let j = parseFile(report)
    removeFile(report)
    result.answers = j["answers"].to(seq[string])
    result.errors = j["errors"].to(seq[string])
  elif code != 0:
    result.errors.add &"{s.year} Day {s.day}: crashed (exit code {code})"

proc runAll(solutions: seq[Solution], execute, locChart: bool): bool =
  ## returns false if any solution failed
  var errors: seq[string]
  var lastYear = -1
  var slocs: seq[(int, int)]
  for s in solutions:
    if s.year != lastYear:
      if locChart: showSlocChart(lastYear, slocs)
      slocs = @[]
      lastYear = s.year
    slocs.add (s.day, s.sloc)
    if execute:
      errors.add run(s).errors
      echo ""
  if locChart:
    showSlocChart(lastYear, slocs)
    echo ""
  if errors.len > 0:
    writeLine(cRed, "Errors:\n" & errors.join("\n"))
  if solutions.len == 0:
    echo "No solutions found. Start one with `./aoc update <year>/<day>`."
  errors.len == 0

# ------------------------------------------------------------------ cli

const usage = """
Usage: ./aoc [arguments]
1) To run the solutions:

 [year]/[day|all]      Solve the specified problems
 today                 Shortcut to the above
 [year]                Solve the whole year
 all                   Solve everything

 loc                   Show the line of code charts

2) To start working on new problems:
login to https://adventofcode.com, then copy your session cookie, and export
it in your console like this (or save it to a file called .session)

 export SESSION=73a37e9a72a...

then run the app with

 update [year]/[day]   Prepares a folder for the given day, updates the input,
                       the readme and creates a solution template.
 update today          Shortcut to the above.

3) To upload your answer:
set up your SESSION variable as above.

 upload [year]/[day]   Upload the answer for the selected year and day.
 upload today          Shortcut to the above.

Extra flags for the nim compiler can be passed in AOC_NIMFLAGS (e.g. -d:danger).
"""

proc today(): (int, int) =
  let dt = now().utc - 5.hours # puzzles unlock at midnight EST
  if dt.month != mDec or dt.monthday > 25:
    raise newException(AocError, "Event is not active. This option works in Dec 1-25 only.")
  (dt.year, dt.monthday.int)

proc parseYearDay(arg: string): (bool, int, int) =
  var y, d: int
  if arg == "today":
    let (y, d) = today()
    return (true, y, d)
  if scanf(arg, "$i/Day$i$.", y, d) or scanf(arg, "$i/$i$.", y, d):
    return (true, y, d)

proc find(year, day: int): Solution =
  let s = Solution(year: year, day: day)
  if not fileExists(s.source):
    raise newException(AocError, &"No solution at {s.source}. Run `./aoc update {year}/{day}` first.")
  s

proc main(): bool =
  result = true
  let args = commandLineParams()
  var y: int
  if args.len == 2 and args[0] == "update" and parseYearDay(args[1])[0]:
    let (_, year, day) = parseYearDay(args[1])
    update(year, day)
  elif args.len == 2 and args[0] == "upload" and parseYearDay(args[1])[0]:
    let (_, year, day) = parseYearDay(args[1])
    let s = find(year, day)
    echo ""
    let r = run(s)
    echo ""
    if r.errors.len > 0:
      writeLine(cRed, "Uhh-ohh the solution doesn't pass the tests...\n")
      return false
    upload(year, day, r.answers)
  elif args.len == 1 and parseYearDay(args[0])[0]:
    let (_, year, day) = parseYearDay(args[0])
    result = runAll(@[find(year, day)], true, true)
  elif args.len == 1 and (scanf(args[0], "$i$.", y) or scanf(args[0], "$i/all$.", y)):
    result = runAll(allSolutions().filterIt(it.year == y), true, true)
  elif args == @["all"]:
    result = runAll(allSolutions(), true, true)
  elif args == @["loc"]:
    result = runAll(allSolutions(), false, true)
  else:
    echo usage

when isMainModule:
  setCurrentDir(getAppDir() / ".." / "..") # the binary lives in build/bin
  try:
    if not main(): quit 1
  except AocError as e:
    writeLine(cRed, e.msg)
    quit 1
