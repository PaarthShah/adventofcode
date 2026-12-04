# https://adventofcode.com/2026/day/3
import aoc

type Tile = enum
  Ground = "."
  Tree = "#"

type Point = tuple[r, c: int]

type Square = array[4, Point] ## Corners in order around the square.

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

proc `+`(a, b: Point): Point =
  (a.r + b.r, a.c + b.c)

proc `-`(a, b: Point): Point =
  (a.r - b.r, a.c - b.c)

proc `[]`*(map: Map, r, c: int): Tile {.inline.} =
  map.tiles[r * map.size + c]

proc `[]`(map: Map, p: Point): Tile {.inline.} =
  map[p.r, p.c]

proc contains(map: Map, p: Point): bool =
  p.r in 0 ..< map.size and p.c in 0 ..< map.size

proc trees(map: Map): seq[Point] =
  ## Tree positions in row-major order.
  for r in 0 ..< map.size:
    for c in 0 ..< map.size:
      if map[r, c] == Tree:
        result.add((r, c))

iterator squares(map: Map): Square =
  ## Every square, at any rotation, whose four corners are trees.
  ## Each pair of trees p, q is tried as an edge; turning the edge 90° gives
  ## the other two corners. Every square has exactly one edge pointing
  ## right and not upwards that has the square on its turned side, so only
  ## those edges are tried and each square is found once.
  let trees = map.trees
  for i in 0 ..< trees.len:
    for j in i + 1 ..< trees.len:
      let p = trees[i]
      let q = trees[j]
      let edge = q - p # row-major order already guarantees edge.r >= 0
      if edge.c < 1:
        continue
      let turn: Point = (edge.c, -edge.r)
      let (s, t) = (q + turn, p + turn)
      if s in map and t in map and map[s] == Tree and map[t] == Tree:
        yield [p, q, s, t]

proc partOne(input: string): int =
  # Only squares aligned with the grid: top edge along a single row
  for square in input.parseGrid.squares:
    if square[0].r == square[1].r:
      inc result

proc partTwo(input: string): int =
  for _ in input.parseGrid.squares:
    inc result

solve "Foggy Forest", partOne, partTwo
