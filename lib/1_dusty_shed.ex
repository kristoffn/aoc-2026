defmodule AOC2026.DustyShed do
  @moduledoc false

  def solve() do
    product_list = read_input()

    IO.puts("Sum of the three most frequent product IDs: #{top_three(product_list, :desc)}")
    IO.puts("Sum of the three least frequent product IDs: #{top_three(product_list, :asc)}")
  end

  defp top_three(products, order) do
    products
    |> Enum.frequencies()
    |> Enum.sort_by(&elem(&1, 1), order)
    |> Enum.take(3)
    |> Enum.map(&elem(&1, 0))
    |> Enum.product()
  end

  defp read_input(path \\ "input/dusty_shed.txt") do
    path
    |> File.read!()
    |> String.split("\n", trim: true)
    |> Enum.map(&String.to_integer(&1))
  end
end
