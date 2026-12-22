defmodule AOC2026.UnfathomableWorkshop do
  @moduledoc false

  @start "T"
  @expansions 8

  def solve() do
    rooms = read_input() |> parse()

    IO.puts("Part 1 steps: #{fewest_steps(rooms, @start, @expansions)}")
  end

  defp fewest_steps(rooms, start, expansions) do
    n = rooms |> Map.values() |> hd() |> Map.fetch!(:mun) |> length()

    level0 = Map.new(rooms, fn {name, %{mun: mun}} -> {name, room_summary(mun)} end)

    {summaries, m} =
      Enum.reduce(1..expansions//1, {level0, 1}, fn _, {prev, m} ->
        next =
          Map.new(rooms, fn {name, %{rec: rec}} -> {name, block_summary(rec, prev, n, m)} end)

        {next, m * n}
      end)

    rec = rooms[start].rec
    neighbors = neighbors_fun(rec, summaries, n)

    sources =
      for {node, {:w, _}} <- boundary(rec, summaries, n, m), do: node

    goal? = fn {_r, c, side, _i} -> side == :e and c == n - 1 end

    {_dist, steps} = search(sources, neighbors, goal?)
    steps
  end

  defp block_summary(rec, prev, n, m) do
    neighbors = neighbors_fun(rec, prev, n)
    bounds = boundary(rec, prev, n, m)
    door_of = Map.new(bounds)

    bounds
    |> Enum.map(fn {node, door} ->
      {dist, _} = search([node], neighbors, fn _ -> false end)

      reach =
        for {other, d} <- dist, other != node, odoor = door_of[other], odoor != nil, into: %{} do
          {odoor, d}
        end

      {door, reach}
    end)
    |> Enum.reject(fn {_door, reach} -> reach == %{} end)
    |> Map.new()
  end

  defp room_summary(mun) do
    n = length(mun)

    open =
      for {line, r} <- Enum.with_index(mun),
          {ch, c} <- Enum.with_index(String.graphemes(line)),
          ch == ".",
          into: MapSet.new(),
          do: {r, c}

    doors =
      [
        {:w, fn k -> {k, 0} end},
        {:e, fn k -> {k, n - 1} end},
        {:n, fn k -> {0, k} end},
        {:s, fn k -> {n - 1, k} end}
      ]
      |> Enum.flat_map(fn {side, cell} ->
        case Enum.find(0..(n - 1), &MapSet.member?(open, cell.(&1))) do
          nil -> []
          k -> [{{side, 0}, cell.(k)}]
        end
      end)

    neighbors = fn {r, c} ->
      for {dr, dc} <- [{1, 0}, {-1, 0}, {0, 1}, {0, -1}],
          MapSet.member?(open, {r + dr, c + dc}),
          do: {{r + dr, c + dc}, 1}
    end

    doors
    |> Enum.map(fn {door, cell} ->
      {dist, _} = search([cell], neighbors, fn _ -> false end)

      reach =
        for {other, ocell} <- doors,
            other != door,
            d = Map.get(dist, ocell),
            d != nil,
            into: %{},
            do: {other, d}

      {door, reach}
    end)
    |> Enum.reject(fn {_door, reach} -> reach == %{} end)
    |> Map.new()
  end

  defp neighbors_fun(rec, prev, n) do
    letter = fn r, c -> rec |> elem(r) |> elem(c) end

    fn {r, c, side, i} ->
      intra =
        for {{s2, i2}, w} <- Map.get(prev[letter.(r, c)], {side, i}, %{}),
            do: {{r, c, s2, i2}, w}

      {nr, nc, nside} =
        case side do
          :e -> {r, c + 1, :w}
          :w -> {r, c - 1, :e}
          :s -> {r + 1, c, :n}
          :n -> {r - 1, c, :s}
        end

      inter =
        if nr >= 0 and nr < n and nc >= 0 and nc < n and
             Map.has_key?(prev[letter.(nr, nc)], {nside, i}) do
          [{{nr, nc, nside, i}, 1}]
        else
          []
        end

      intra ++ inter
    end
  end

  defp boundary(rec, prev, n, m) do
    for r <- 0..(n - 1),
        c <- 0..(n - 1),
        {side, i} <- Map.keys(prev[rec |> elem(r) |> elem(c)]),
        door = outer_door(side, r, c, i, n, m),
        door != nil do
      {{r, c, side, i}, door}
    end
  end

  defp outer_door(:w, r, 0, i, _n, m), do: {:w, r * m + i}
  defp outer_door(:e, r, c, i, n, m) when c == n - 1, do: {:e, r * m + i}
  defp outer_door(:n, 0, c, i, _n, m), do: {:n, c * m + i}
  defp outer_door(:s, r, c, i, n, m) when r == n - 1, do: {:s, c * m + i}
  defp outer_door(_, _, _, _, _, _), do: nil

  defp search(sources, neighbors, goal?) do
    queue = Enum.reduce(sources, :gb_sets.empty(), &:gb_sets.add({0, &1}, &2))
    dist = Map.new(sources, &{&1, 0})
    loop(queue, dist, neighbors, goal?)
  end

  defp loop(queue, dist, neighbors, goal?) do
    if :gb_sets.is_empty(queue) do
      {dist, nil}
    else
      {{d, node}, queue} = :gb_sets.take_smallest(queue)

      cond do
        d > Map.fetch!(dist, node) ->
          loop(queue, dist, neighbors, goal?)

        goal?.(node) ->
          {dist, d}

        true ->
          {queue, dist} =
            Enum.reduce(neighbors.(node), {queue, dist}, fn {nb, w}, {q, ds} ->
              nd = d + w

              if nd < Map.get(ds, nb, :infinity) do
                {:gb_sets.add({nd, nb}, q), Map.put(ds, nb, nd)}
              else
                {q, ds}
              end
            end)

          loop(queue, dist, neighbors, goal?)
      end
    end
  end

  defp read_input(path \\ "input/unfathomable_workshop.txt") do
    path
    |> File.read!()
    |> String.trim()
  end

  defp parse(input) do
    input
    |> String.split("\n")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.chunk_while(
      [],
      fn line, acc ->
        if String.starts_with?(line, "Room") and acc != [] do
          {:cont, Enum.reverse(acc), [line]}
        else
          {:cont, [line | acc]}
        end
      end,
      fn
        [] -> {:cont, []}
        acc -> {:cont, Enum.reverse(acc), []}
      end
    )
    |> Map.new(&parse_room/1)
  end

  defp parse_room([header | grids]) do
    [_, name] = Regex.run(~r/^Room "(.)":$/, header)
    {rec, mun} = Enum.split(grids, div(length(grids), 2))

    rec =
      rec
      |> Enum.map(&(&1 |> String.graphemes() |> List.to_tuple()))
      |> List.to_tuple()

    {name, %{rec: rec, mun: mun}}
  end
end
