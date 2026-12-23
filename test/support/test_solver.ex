defmodule Alaypz.TestSolver do
  @moduledoc """
  A greedy tetromino solver for tests: per piece it tries every
  (rotation × column) landing against the pure engine, keeps the
  hole-free ("flat") placements when any exist, and picks by
  lines-cleared / holes / stack height / bumpiness. Good enough to place
  40+ pieces without topping out — the regime where the anti-cheat
  detector's piece floor lets a verdict fire.
  """
  alias Alaypz.Game

  @doc "The best `{rotations, dx}` plan for `game`, or `nil` when none survives."
  def plan(game) do
    {cx, _cy} = game.pos

    for rot <- 0..3,
        dx <- -7..7,
        reduce: [] do
      acc ->
        pre =
          game
          |> rot_n(rot)
          |> shift_to(cx + dx)

        {ghost, g} = {Game.payload(pre).ghost, Game.apply(pre, :hard)}

        [{rot, dx, g, supported?(pre, ghost)} | acc]
    end
    |> Enum.filter(fn {_, _, g, _} -> g.status == :playing end)
    |> then(fn c ->
      flat = Enum.filter(c, fn {_, _, _, sup} -> sup end)
      if flat == [], do: c, else: flat
    end)
    |> Enum.min_by(fn {_, _, g, _} -> score(g) end, fn -> nil end)
  end

  # Every landing cell rests on support (filled cell, floor, or the
  # piece itself): the placement creates no new holes.
  defp supported?(pre, ghost) do
    board = pre.board
    set = MapSet.new(ghost)

    Enum.all?(ghost, fn {x, y} ->
      MapSet.member?(set, {x, y + 1}) ||
        y == 19 ||
        Enum.at(Enum.at(board, y + 1), x) != nil
    end)
  end

  defp rot_n(g, 0), do: g
  defp rot_n(g, n), do: g |> Game.apply(:cw) |> rot_n(n - 1)

  defp shift_to(g, target_x) do
    {cx, _} = g.pos
    dx = target_x - cx
    dir = if dx >= 0, do: :right, else: :left

    Enum.reduce_while(1..max(abs(dx), 1), g, fn _, acc ->
      case Game.apply(acc, dir) do
        ^acc -> {:halt, acc}
        next -> {:cont, next}
      end
    end)
  end

  # Lower is better.
  defp score(g) do
    rows = Enum.reverse(g.board)

    # Column height = topmost filled cell counted from the floor; holes
    # above a gap do not count.
    heights =
      for x <- 0..9 do
        col = rows |> Enum.map(fn r -> Enum.at(r, x) end) |> Enum.reverse()

        case Enum.find_index(col, &(&1 != nil)) do
          nil -> 0
          i -> i + 1
        end
      end

    holes =
      for x <- 0..9, y <- 1..19, reduce: 0 do
        acc ->
          cell = Enum.at(Enum.at(g.board, 19 - y), x)

          above_empty? =
            Enum.all?(0..(y - 1), fn yy -> Enum.at(Enum.at(g.board, 19 - yy), x) == nil end)

          acc + if(cell == nil && above_empty?, do: 1, else: 0)
      end

    bump =
      heights
      |> Enum.chunk_every(2, 1, :discard)
      |> Enum.map(fn [a, b] -> abs(a - b) end)
      |> Enum.sum()

    {-g.lines * 100, holes * 8, Enum.max(heights), Enum.sum(heights), bump}
  end
end
