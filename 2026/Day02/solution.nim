# https://adventofcode.com/2026/day/2
import aoc

let waypoints = {'r': 0, 'o': 1, 'y': 2, 'g': 3, 'b': 4, 'v': 5}.toTable

proc partOne(input: string): int =
  var current = waypoints['r']
  for color in input:
    let target = waypoints[color]
    let distance = (target - current + 6) mod 6
    result += (if distance == 0: 6 else: distance)
    current = target

proc partTwo(input: string): auto =
  0

solve "Fulminating Farmland", partOne, partTwo
