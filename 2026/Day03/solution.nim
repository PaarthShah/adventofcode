# https://adventofcode.com/2026/day/3
import aoc

type Tile = enum
  Ground = "."
  Tree = "#"

type Square = object
  r1, c1, r2, c2: int

type Map* = object
  size*: int
  tiles*: seq[Tile]

proc parseGrid*(input: string): Map =
  ## Parse a Grid string into a Map
  let lines = input.strip().splitLines()
  let size = lines.len
  var tiles = newSeqOfCap[Tile](size * size)

  for line in lines:
    assert line.len == size, "Input must be a square grid"
    for c in line:
      tiles.add(parseEnum[Tile]($c))

  Map(size: size, tiles: tiles)

proc `[]`*(map: Map, r, c: int): Tile {.inline.} =
  map.tiles[r * map.size + c]

iterator squares(map: Map): Square =
  ## Every axis-aligned square (side >= 1) whose four corners are trees.
  ## Each pair of trees on the same row forms a top edge; the side length
  ## then fixes where the two bottom corners must be.
  for r1 in 0 ..< map.size:
    for c1 in 0 ..< map.size:
      if map[r1, c1] != Tree:
        continue
      for c2 in c1 + 1 ..< map.size:
        let r2 = r1 + (c2 - c1)
        if r2 >= map.size:
          break
        if map[r1, c2] == Tree and map[r2, c1] == Tree and map[r2, c2] == Tree:
          yield Square(r1: r1, c1: c1, r2: r2, c2: c2)

proc partOne(input: string): auto =
  var count = 0
  for _ in input.parseGrid.squares:
    inc count
  count

proc partTwo(input: string): auto =
  0

solve "Foggy Forest", partOne, partTwo
