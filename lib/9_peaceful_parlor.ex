defmodule AOC2026.PeacefulParlor do
  @moduledoc false

  @dirs [:n, :e, :s, :w]

  @shapes %{
    "|" => [:n, :s],
    "-" => [:e, :w],
    "F" => [:s, :e],
    "7" => [:s, :w],
    "L" => [:n, :e],
    "J" => [:n, :w],
    "#" => []
  }

  @print_time %{"|" => 2, "-" => 3, "F" => 5, "7" => 7, "L" => 11, "J" => 13}
  @traces ["|", "-", "F", "7", "L", "J"]

  @spec solve() :: :ok
  def solve() do
    grid = read_input()

    IO.puts("Partially-repaired mainboard: #{part_one(grid)} microseconds")
    IO.puts("Fully-repaired mainboard: #{part_two(grid)} microseconds")
  end

  defp part_one(grid) do
    grid
    |> propagate(Map.keys(grid))
    |> IO.puts()
  end

  defp part_two(grid) do
    grid
    |> search(Map.keys(grid))
    |> print_time()
  end

  defp print_time(grid) do
    Enum.reduce(grid, 0, fn
      {{row, col}, [shape]}, total when shape != "#" ->
        total + @print_time[shape] * (1 + row + 1000 * col)

      _, total ->
        total
    end)
  end

  defp search(grid, queue) do
    case settle(grid, queue) do
      :error ->
        nil

      grid ->
        case pick(grid) do
          nil ->
            grid

          {pos, cands} ->
            Enum.find_value(cands, fn shape ->
              search(Map.put(grid, pos, [shape]), [pos | neighbours(grid, pos)])
            end)
        end
    end
  end

  defp pick(grid) do
    grid
    |> Enum.filter(fn {_, c} -> match?([_, _ | _], c) end)
    |> Enum.min_by(
      fn {_, c} -> {if(forced(c) == [], do: 1, else: 0), length(c)} end,
      fn -> nil end
    )
  end

  defp settle(grid, queue) do
    with %{} = grid <- propagate(grid, queue),
         {:ok, grid, changed} <- break_loops(grid) do
      if changed == [] do
        grid
      else
        settle(grid, changed ++ Enum.flat_map(changed, &neighbours(grid, &1)))
      end
    end
  end

  defp propagate(grid, []), do: grid

  defp propagate(grid, [pos | rest]) do
    case Map.fetch!(grid, pos) do
      ["#"] ->
        propagate(grid, rest)

      cands ->
        new = Enum.filter(cands, &valid?(&1, pos, grid))

        cond do
          new == [] -> :error
          new == cands -> propagate(grid, rest)
          true -> propagate(Map.put(grid, pos, new), neighbours(grid, pos) ++ rest)
        end
    end
  end

  defp valid?(shape, pos, grid) do
    connections = @shapes[shape]

    Enum.all?(@dirs, fn dir ->
      has? = dir in connections
      neighbour = Map.get(grid, step(pos, dir), ["#"])

      Enum.any?(neighbour, fn n_shape ->
        opposite(dir) in @shapes[n_shape] == has?
      end)
    end)
  end

  defp forced(["#"]), do: []
  defp forced(cands), do: Enum.filter(@dirs, fn d -> Enum.all?(cands, &(d in @shapes[&1])) end)

  defp break_loops(grid) do
    comp = label(grid)
    total = Enum.count(grid, fn {_, c} -> c != ["#"] end)

    if Enum.any?(comp, fn {_, {_, size, edges}} -> edges >= size and size < total end) do
      :error
    else
      {grid, changed} =
        Enum.reduce(grid, {grid, []}, fn
          {pos, [_, _ | _] = cands}, {acc, changed} ->
            {id, size, _} = comp[pos]
            fixed = forced(cands)

            bad =
              for d <- @dirs,
                  d not in fixed,
                  match?({^id, _, _}, comp[step(pos, d)]),
                  size < total,
                  do: d

            if bad == [] do
              {acc, changed}
            else
              new = Enum.reject(cands, fn s -> Enum.any?(bad, &(&1 in @shapes[s])) end)

              if new == [],
                do: {Map.put(acc, pos, []), [pos | changed]},
                else: {Map.put(acc, pos, new), [pos | changed]}
            end

          _, acc ->
            acc
        end)

      if Enum.any?(grid, fn {_, c} -> c == [] end), do: :error, else: {:ok, grid, changed}
    end
  end

  defp label(grid) do
    Enum.reduce(grid, %{}, fn {pos, cands}, comp ->
      if cands == ["#"] or Map.has_key?(comp, pos) do
        comp
      else
        members = reach(grid, [pos], MapSet.new([pos]))
        size = MapSet.size(members)
        degrees = members |> Enum.map(&length(forced(grid[&1]))) |> Enum.sum()

        Enum.reduce(members, comp, &Map.put(&2, &1, {pos, size, div(degrees, 2)}))
      end
    end)
  end

  defp reach(_grid, [], seen), do: seen

  defp reach(grid, [pos | rest], seen) do
    next =
      for d <- forced(grid[pos]),
          n = step(pos, d),
          not MapSet.member?(seen, n),
          do: n

    reach(grid, next ++ rest, Enum.into(next, seen))
  end

  defp neighbours(grid, pos) do
    for dir <- @dirs, n = step(pos, dir), Map.has_key?(grid, n), do: n
  end

  defp step({r, c}, :n), do: {r - 1, c}
  defp step({r, c}, :s), do: {r + 1, c}
  defp step({r, c}, :e), do: {r, c + 1}
  defp step({r, c}, :w), do: {r, c - 1}

  defp opposite(:n), do: :s
  defp opposite(:s), do: :n
  defp opposite(:e), do: :w
  defp opposite(:w), do: :e

  defp read_input(path \\ "input/peaceful_parlor.txt") do
    path
    |> File.read!()
    |> parse()
  end

  defp parse(text) do
    for {line, row} <- text |> String.split("\n", trim: true) |> Enum.with_index(),
        {char, col} <- line |> String.graphemes() |> Enum.with_index(),
        into: %{} do
      {{row, col}, if(char == ".", do: @traces, else: [char])}
    end
  end
end
