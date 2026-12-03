## Tiny ANSI terminal helpers.

import std/os

type Color* = enum
  cGray, cDarkGray, cWhite, cRed, cGreen, cDarkGreen, cYellow, cCyan

let useColor = not existsEnv("NO_COLOR")

proc code(c: Color): string =
  case c
  of cDarkGreen: "32"
  of cDarkGray: "37"
  of cGray: "90"
  of cRed: "91"
  of cGreen: "92"
  of cYellow: "93"
  of cCyan: "96"
  of cWhite: "97"

proc colored*(text: string, c: Color): string =
  if useColor: "\e[" & c.code & "m" & text & "\e[0m" else: text

proc write*(c: Color, text: string) =
  stdout.write colored(text, c)

proc writeLine*(c: Color, text = "") =
  stdout.write colored(text, c) & "\n"
