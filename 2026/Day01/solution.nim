# https://adventofcode.com/2026/day/1
import aoc

proc threeMostCommonIds(input: string, order: SortOrder): int =
  var numbers = input
    .strip
    .splitLines
    .map(parseInt)
    .toCountTable
  numbers.sort(order)
  numbers.keys.toSeq[0..2].prod

proc partOne(input: string): auto =
  threeMostCommonIds(input, SortOrder.Descending)

proc partTwo(input: string): auto =
  threeMostCommonIds(input, SortOrder.Ascending)

solve "Dusty Shed", partOne, partTwo
