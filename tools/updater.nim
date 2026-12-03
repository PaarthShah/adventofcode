## Talks to adventofcode.com: downloads puzzles / inputs and uploads answers.

import std/[httpclient, os, strutils, strformat, uri]
{.push warning[Deprecated]: off.}
import std/htmlparser
{.pop.}
import aoc/[problem, term]

const baseUrl = "https://adventofcode.com"

type AocError* = object of CatchableError

proc dayDir*(year, day: int): string = $year / ("Day" & align($day, 2, '0'))

proc session(): string =
  result = getEnv("SESSION").strip
  if result == "" and fileExists(".session"):
    result = readFile(".session").strip
  if result == "":
    raise newException(AocError,
      "Missing session cookie. Log in to https://adventofcode.com, copy the value of the\n" &
      "`session` cookie and either `export SESSION=...` or save it to the .session file.")

proc client(): HttpClient =
  # AoC asks automated tools to identify themselves; set AOC_USER_AGENT to e.g.
  # "github.com/you/adventofcode by you@example.com".
  let ua = getEnv("AOC_USER_AGENT", "adventofcode-nim (encse/adventofcode style runner)")
  newHttpClient(userAgent = ua, headers = newHttpHeaders({"Cookie": "session=" & session()}))

proc fetch(c: HttpClient, path: string): string =
  let resp = c.get(baseUrl & path)
  if not resp.code.is2xx:
    raise newException(AocError, &"Could not fetch {path}: {resp.status}\n{resp.body.strip}")
  resp.body

proc writeFileLogged(path, content: string) =
  echo "Writing ", path
  writeFile(path, content)

proc solutionTemplate(p: Problem): string = &"""
# {baseUrl}/{p.year}/day/{p.day}
import aoc

proc partOne(input: string): auto =
  0

proc partTwo(input: string): auto =
  0

solve "{p.title.replace("\"", "\\\"")}", partOne, partTwo
"""

proc yearReadme(year: int): string = &"""
# Advent of Code ({year})
Check out {baseUrl}/{year}.
"""

const notesMarker = "_Read the [full puzzle]"

proc dayReadme(p: Problem, existing: string): string =
  ## The puzzle intro is regenerated; anything you wrote below it is kept.
  result = p.contentMd
  let i = existing.find(notesMarker)
  if i >= 0:
    let eol = existing.find('\n', i)
    if eol >= 0:
      let notes = existing[eol + 1 .. ^1].strip(trailing = false, chars = {'\n'})
      if notes.strip != "": result = result.strip(leading = false) & "\n\n" & notes

proc downloadProblem(c: HttpClient, year, day: int): Problem =
  let url = &"{baseUrl}/{year}/day/{day}"
  writeLine(cGreen, "Updating " & url)
  parseProblem(year, day, url, c.fetch(&"/{year}/day/{day}"))

proc update*(year, day: int) =
  let c = client()
  defer: c.close()
  let p = downloadProblem(c, year, day)
  let dir = dayDir(year, day)
  createDir(dir)

  writeFileLogged($year / "README.md", yearReadme(year))

  let readme = dir / "README.md"
  writeFileLogged(readme, dayReadme(p, if fileExists(readme): readFile(readme) else: ""))
  if not fileExists(dir / "input.in"): # inputs never change, don't fetch them twice
    writeFileLogged(dir / "input.in", c.fetch(&"/{year}/day/{day}/input"))
  if p.answers.len > 0:
    writeFileLogged(dir / "input.refout", p.answers.join("\n") & "\n")
  if not fileExists(dir / "solution.nim"):
    writeFileLogged(dir / "solution.nim", solutionTemplate(p))

proc upload*(year, day: int, answers: seq[string]) =
  let c = client()
  defer: c.close()
  let p = downloadProblem(c, year, day)
  echo ""
  if p.answers.len >= 2:
    echo "Both parts of this puzzle are complete!\n"
    return
  if answers.len <= p.answers.len:
    echo &"You need to work on part {p.answers.len + 1}\n"
    return

  let level = p.answers.len + 1
  let answer = answers[p.answers.len]
  echo &"Uploading answer ({answer}) for part {level}..."
  c.headers["Content-Type"] = "application/x-www-form-urlencoded"
  let resp = c.post(&"{baseUrl}/{year}/day/{day}/answer",
                    body = encodeQuery({"level": $level, "answer": answer}))
  if not resp.code.is2xx:
    raise newException(AocError, &"Upload failed: {resp.status}")

  let article = parseHtml(resp.body).findFirst("article")
  var text = if article == nil: resp.body else: article.textContent
  for cut in ["[Continue to Part Two", "You have completed Day", "(You guessed"]:
    let i = text.find(cut)
    if i >= 0: text = text[0 ..< i]
  text = text.replace("  ", "\n").strip

  if text.startsWith("That's the right answer") or "You've finished every puzzle" in text:
    writeLine(cGreen, text & "\n")
    update(year, day)
  elif text.startsWith("That's not the right answer") or text.startsWith("You gave an answer too recently"):
    writeLine(cRed, text & "\n")
  else:
    writeLine(cWhite, text & "\n")
