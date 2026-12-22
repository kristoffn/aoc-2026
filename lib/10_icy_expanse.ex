defmodule AOC2026.IcyExpanse do
  import Bitwise

  @dirs [{-1, 0}, {1, 0}, {0, -1}, {0, 1}]
  @far 1_000_000

  @spec solve() :: :ok
  def solve() do
    regions = read_input()

    IO.puts("Product of minimum instructions: #{part_one(regions)}")
    IO.puts("Product of broadcast instructions: #{part_two(regions)}")
  end

  defp part_one(regions) do
    regions
    |> Enum.map(&min_instructions/1)
    |> Enum.product()
  end

  defp part_two(regions) do
    regions
    |> Enum.map(&broadcast/1)
    |> Enum.product()
  end

  defp broadcast(%{open: open, robots: robots, shelters: shelters}) do
    tiles = open |> MapSet.to_list() |> Enum.sort()
    index = tiles |> Enum.with_index() |> Map.new()
    n = length(tiles)

    moves =
      for {dr, dc} <- @dirs do
        tiles
        |> Enum.map(fn {r, c} -> Map.get(index, {r + dr, c + dc}, -1) end)
        |> List.to_tuple()
      end

    adj =
      tiles
      |> Enum.map(fn pos -> for nb <- neighbours(pos), i = index[nb], do: i end)
      |> List.to_tuple()

    sd =
      for s <- shelters do
        d = multi_bfs(adj, [index[s]])
        0..(n - 1) |> Enum.map(&Map.get(d, &1, @far)) |> List.to_tuple()
      end

    start = robots |> Enum.map(&index[&1]) |> Enum.sort()
    ctx = {moves, sd}
    h = heuristic(start, sd)

    astar(:gb_sets.singleton({h, 0, start}), %{start => 0}, ctx)
  end

  # A*, i'm tired boss...
  defp astar(open_set, best, {moves, sd} = ctx) do
    if :gb_sets.is_empty(open_set), do: raise("no broadcast solution")

    {{_f, neg_g, state}, open_set} = :gb_sets.take_smallest(open_set)
    g = -neg_g

    cond do
      Map.fetch!(best, state) < g ->
        astar(open_set, best, ctx)

      heuristic(state, sd) == 0 ->
        g

      true ->
        occupied = MapSet.new(state)

        {open_set, best} =
          Enum.reduce(moves, {open_set, best}, fn table, {set, best} ->
            next =
              state
              |> Enum.map(fn p ->
                if can_move?(p, table, occupied), do: elem(table, p), else: p
              end)
              |> Enum.sort()

            g2 = g + 1

            if g2 < Map.get(best, next, :infinity) do
              {:gb_sets.add({g2 + heuristic(next, sd), -g2, next}, set), Map.put(best, next, g2)}
            else
              {set, best}
            end
          end)

        astar(open_set, best, ctx)
    end
  end

  defp can_move?(p, table, occupied) do
    t = elem(table, p)
    t != -1 and (not MapSet.member?(occupied, t) or can_move?(t, table, occupied))
  end

  defp heuristic(state, sd) do
    rows = for p <- state, do: for(d <- sd, do: elem(d, p))
    cands = rows |> List.flatten() |> Enum.uniq() |> Enum.sort() |> List.to_tuple()
    first_feasible(cands, 0, tuple_size(cands) - 1, rows)
  end

  defp first_feasible(cands, lo, hi, _rows) when lo >= hi, do: elem(cands, lo)

  defp first_feasible(cands, lo, hi, rows) do
    mid = div(lo + hi, 2)

    if matchable?(rows, elem(cands, mid)),
      do: first_feasible(cands, lo, mid, rows),
      else: first_feasible(cands, mid + 1, hi, rows)
  end

  defp matchable?(rows, t) do
    adjt =
      rows
      |> Enum.map(fn row ->
        for {d, i} <- Enum.with_index(row), d <= t, do: i
      end)
      |> List.to_tuple()

    result =
      Enum.reduce_while(0..(tuple_size(adjt) - 1), %{}, fn r, match ->
        case augment(r, adjt, match, MapSet.new()) do
          {:ok, m, _} -> {:cont, m}
          {:error, _} -> {:halt, false}
        end
      end)

    result != false
  end

  defp augment(r, adjt, match, seen) do
    Enum.reduce_while(elem(adjt, r), {:error, seen}, fn s, {:error, seen} ->
      if MapSet.member?(seen, s) do
        {:cont, {:error, seen}}
      else
        seen = MapSet.put(seen, s)

        case Map.fetch(match, s) do
          :error ->
            {:halt, {:ok, Map.put(match, s, r), seen}}

          {:ok, r2} ->
            case augment(r2, adjt, match, seen) do
              {:ok, m, seen} -> {:halt, {:ok, Map.put(m, s, r), seen}}
              {:error, seen} -> {:cont, {:error, seen}}
            end
        end
      end
    end)
  end

  defp multi_bfs(adj, sources) do
    level(adj, sources, Map.new(sources, &{&1, 0}), 0)
  end

  defp level(_adj, [], dist, _depth), do: dist

  defp level(adj, frontier, dist, depth) do
    {next, dist} =
      Enum.reduce(frontier, {[], dist}, fn p, acc ->
        Enum.reduce(elem(adj, p), acc, fn nb, {queue, seen} ->
          if Map.has_key?(seen, nb),
            do: {queue, seen},
            else: {[nb | queue], Map.put(seen, nb, depth + 1)}
        end)
      end)

    level(adj, next, dist, depth + 1)
  end

  defp min_instructions(%{open: open, robots: robots, shelters: shelters}) do
    indexed = Enum.with_index(shelters)

    options =
      for robot <- robots do
        dists = distances(open, robot)

        for {shelter, i} <- indexed, d = dists[shelter], do: {i, d}
      end

    options
    |> Enum.reduce(%{0 => 0}, fn robot_options, states ->
      for {mask, cost} <- states,
          {i, d} <- robot_options,
          (mask &&& 1 <<< i) == 0,
          reduce: %{} do
        acc -> Map.update(acc, mask ||| 1 <<< i, cost + d, &min(&1, cost + d))
      end
    end)
    |> Map.values()
    |> Enum.min()
  end

  defp distances(open, start), do: bfs(open, [start], %{start => 0}, 0)

  defp bfs(_open, [], dists, _depth), do: dists

  defp bfs(open, frontier, dists, depth) do
    {next, dists} =
      Enum.reduce(frontier, {[], dists}, fn pos, acc ->
        Enum.reduce(neighbours(pos), acc, fn nb, {queue, seen} ->
          if MapSet.member?(open, nb) and not Map.has_key?(seen, nb) do
            {[nb | queue], Map.put(seen, nb, depth + 1)}
          else
            {queue, seen}
          end
        end)
      end)

    bfs(open, next, dists, depth + 1)
  end

  defp neighbours({r, c}), do: [{r - 1, c}, {r + 1, c}, {r, c - 1}, {r, c + 1}]

  defp read_input(path \\ "input/icy_expanse.txt") do
    path
    |> File.read!()
    |> parse()
  end

  defp parse(text) do
    regions =
      text
      |> String.replace("\r", "")
      |> String.split(~r/\n\s*\n/, trim: true)
      |> Enum.map(&parse_region/1)

    if regions == [], do: raise("no regions parsed from input")
    regions
  end

  defp parse_region(block) do
    cells =
      for {line, row} <- block |> String.split("\n", trim: true) |> Enum.with_index(),
          {char, col} <- line |> String.graphemes() |> Enum.with_index(),
          char != "#",
          do: {{row, col}, char}

    %{
      open: MapSet.new(cells, &elem(&1, 0)),
      robots: for({pos, "@"} <- cells, do: pos),
      shelters: for({pos, "S"} <- cells, do: pos)
    }
  end
end
