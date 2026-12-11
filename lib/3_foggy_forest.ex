defmodule AOC2026.FoggyForest do
  @moduledoc false

  def solve() do
    grid = read_input()

    IO.puts("Number of squares without rotation: #{count_squares(grid, false)}")
    IO.puts("Number of squares with rotation: #{count_squares(grid, true)}")
  end

  defp count_squares(grid, rotated?) do
    trees =
      grid
      |> Enum.with_index()
      |> Enum.flat_map(fn {row, y} ->
        row
        |> String.graphemes()
        |> Enum.with_index()
        |> Enum.filter(fn {cell, _x} -> cell == "#" end)
        |> Enum.map(fn {_cell, x} -> {x, y} end)
      end)
      |> MapSet.new()

    if rotated? do
      div(count_diagonal_squares(trees), 2)
    else
      count_aligned_squares(trees)
    end
  end

  defp count_aligned_squares(trees) do
    Enum.reduce(trees, 0, fn {x1, y1}, total ->
      Enum.reduce(trees, total, fn {x2, y2}, acc ->
        if x2 > x1 and y2 > y1 do
          side = x2 - x1

          if y2 - y1 == side and
               MapSet.member?(trees, {x1, y2}) and
               MapSet.member?(trees, {x2, y1}) do
            acc + 1
          else
            acc
          end
        else
          acc
        end
      end)
    end)
  end

  defp count_diagonal_squares(trees) do
    tree_list = MapSet.to_list(trees)

    tree_list
    |> Enum.with_index()
    |> Enum.reduce(0, fn {{x1, y1}, i}, total ->
      tree_list
      |> Enum.drop(i + 1)
      |> Enum.reduce(total, fn {x2, y2}, acc ->
        dx = x2 - x1
        dy = y2 - y1

        bx2 = 2 * x1 + dx - dy
        by2 = 2 * y1 + dy + dx

        cx2 = 2 * x1 + dx + dy
        cy2 = 2 * y1 + dy - dx

        if rem(bx2, 2) == 0 and rem(by2, 2) == 0 and
             rem(cx2, 2) == 0 and rem(cy2, 2) == 0 do
          b = {div(bx2, 2), div(by2, 2)}
          c = {div(cx2, 2), div(cy2, 2)}

          if MapSet.member?(trees, b) and MapSet.member?(trees, c) do
            acc + 1
          else
            acc
          end
        else
          acc
        end
      end)
    end)
  end

  defp read_input(path \\ "input/foggy_forest.txt") do
    path
    |> File.read!()
    |> String.split("\n", trim: true)
  end
end
