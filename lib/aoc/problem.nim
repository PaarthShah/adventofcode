## Extracts the title and the already accepted answers from an adventofcode.com
## puzzle page. The puzzle text itself is deliberately not copied: AoC asks that
## repositories don't include puzzle text or inputs (https://adventofcode.com/about).

import std/[xmltree, strutils]
{.push warning[Deprecated]: off.}
import std/htmlparser # stdlib copy still works fine in Nim 2.x
{.pop.}

type Problem* = object
  year*, day*: int
  title*: string
  contentMd*: string
  answers*: seq[string]

proc textContent*(n: XmlNode): string =
  case n.kind
  of xnText, xnCData: n.text
  of xnEntity: "&" & n.text & ";"
  of xnElement: (var s = ""; (for c in n: s.add c.textContent); s)
  else: ""

iterator elementsByTag*(n: XmlNode, tag: string): XmlNode =
  ## depth first, document order
  var stack = @[n]
  while stack.len > 0:
    let x = stack.pop
    if x.kind == xnElement:
      if x.tag == tag: yield x
      for i in countdown(x.len - 1, 0): stack.add x[i]

proc findFirst*(n: XmlNode, tag: string): XmlNode =
  for x in n.elementsByTag(tag): return x

proc parseAnswers(doc: XmlNode): seq[string] =
  ## Accepted answers live in `<p>Your puzzle answer was <code>42</code>.</p>`
  ## right after each part's <article>.
  let main = doc.findFirst("main")
  if main == nil: return
  var afterArticle = false
  for c in main:
    if c.kind != xnElement: continue
    if c.tag == "article":
      afterArticle = true
    elif afterArticle and c.tag == "p":
      let code = c.findFirst("code")
      if code != nil and "answer" in c.textContent:
        result.add code.textContent
        afterArticle = false

proc parseProblem*(year, day: int, url, html: string): Problem =
  let doc = parseHtml(html)
  var title = doc.findFirst("h2").textContent  # "--- Day 1: Title ---"
  let colon = title.find(": ")
  if colon >= 0 and title.endsWith(" ---"): title = title[colon + 2 .. ^5]
  Problem(year: year, day: day, title: title, answers: parseAnswers(doc),
          contentMd: "## --- Day " & $day & ": " & title & " ---\n\n" &
                     "_Read the [full puzzle](" & url & ") on adventofcode.com._\n")
