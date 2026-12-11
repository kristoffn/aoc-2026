defmodule AOC2026.PerilousPier do
  @moduledoc false

  def solve() do
    barcodes = read_input()

    IO.puts(
      "Total instructions for all barcodes: #{Enum.map(barcodes, &min_instructions/1) |> Enum.sum()}"
    )

    IO.puts("Instructions for giant barcode: #{barcodes |> Enum.join() |> min_instructions()}")
  end

  defp min_instructions(barcode) do
    chars = String.graphemes(barcode)
    len = length(chars)

    Enum.find(1..len, fn period ->
      chars
      |> Enum.with_index()
      |> Enum.reject(fn {char, _index} -> char == "?" end)
      |> Enum.group_by(fn {_char, index} -> rem(index, period) end)
      |> Enum.all?(fn {_position, group} ->
        group
        |> Enum.map(&elem(&1, 0))
        |> Enum.uniq()
        |> length() == 1
      end)
    end)
  end

  defp read_input(path \\ "input/perilous_pier.txt") do
    path
    |> File.read!()
    |> String.split("\n", trim: true)
  end
end
