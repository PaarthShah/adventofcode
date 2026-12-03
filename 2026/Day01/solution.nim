# https://adventofcode.com/2026/day/1
import aoc

proc partOne(input: string): int =
  var numbers = input
    .strip
    .splitLines
    .map(parseInt)
    .toCountTable
  numbers.sort
  numbers.keys.toSeq[0..2].prod

proc partTwo(input: string): auto =
  0

solve "Dusty Shed", partOne, partTwo
