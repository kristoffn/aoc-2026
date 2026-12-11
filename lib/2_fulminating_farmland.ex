defmodule AOC2026.FulminatingFarmland do
  @moduledoc false

  def solve() do
    instructions = read_input()

    IO.puts("Distance with the original robot program: #{travel_distance(instructions)}")
    IO.puts("Distance with the optimized robot program: #{max_travel_distance(instructions)}")
  end

  defp travel_distance(instructions) do
    color_map = %{
      "r" => 0,
      "o" => 1,
      "y" => 2,
      "g" => 3,
      "b" => 4,
      "v" => 5
    }

    instructions
    |> Enum.reduce(0, fn color, position ->
      target = color_map[color]
      current = rem(position, 6)

      steps = rem(target - current + 6, 6)
      steps = if steps == 0, do: 6, else: steps

      position + steps
    end)
  end

  defp max_travel_distance(instructions) do
    colors = {"r", "o", "y", "g", "b", "v"}
    color_counts = Enum.frequencies(instructions)

    instructions
    |> Enum.reduce({0, color_counts}, fn _, {position, counts} ->
      current = rem(position, 6)

      steps =
        Enum.find(6..1//-1, fn steps ->
          target = rem(current + steps, 6)
          color = elem(colors, target)
          Map.get(counts, color, 0) > 0
        end)

      target = rem(current + steps, 6)
      color = elem(colors, target)

      counts = Map.update!(counts, color, &(&1 - 1))

      {position + steps, counts}
    end)
    |> elem(0)
  end

  defp read_input(path \\ "input/fulminating_farmland.txt") do
    path
    |> File.read!()
    |> String.trim()
    |> String.graphemes()
  end
end
