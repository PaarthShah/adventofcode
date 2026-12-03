# https://adventofcode.com/2026/day/1
import aoc

proc threeMostCommonIds(input: string, order: SortOrder): int =
  input
    .splitLines
    .map(parseInt)
    .toCountTable
    .dup(sort(order))
    .keys
    .toSeq[0..2]
    .prod

proc partOne(input: string): auto =
  threeMostCommonIds(input, Descending)

proc partTwo(input: string): auto =
  threeMostCommonIds(input, Ascending)

solve "Dusty Shed", partOne, partTwo
