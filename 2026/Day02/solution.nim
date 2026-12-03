# https://adventofcode.com/2026/day/2
import aoc

const colors = "roygbv"

proc routeLength(route: string): int =
  ## Steps travelled forward around the colour ring, starting at 'r'.
  ## Landing on the colour you're already on is a full lap (6).
  var current = 'r'
  for color in route:
    result += floorMod(colors.find(color) - colors.find(current) - 1, colors.len) + 1
    current = color

proc partOne(input: string): auto =
  routeLength(input)

proc partTwo(input: string): auto =
  # Group each colour together, walking the ring backwards from 'r'
  # (r, v, b, g, y, o): repeats cost 6 and every colour change costs 5.
  input
    .sortedByIt(floorMod(-colors.find(it), colors.len))
    .join
    .routeLength

solve "Fulminating Farmland", partOne, partTwo
