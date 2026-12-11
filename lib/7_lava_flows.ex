defmodule AOC2026.LavaFlows do
  @moduledoc false

  def solve() do
    constraints = read_input() |> parse_constraints()

    {px, bad_x} = solve_axis(constraints, 0)
    {py, bad_y} = solve_axis(constraints, 1)

    IO.puts("Constraints: #{length(constraints)}")
    IO.puts("Determined: #{count_determined(px, py)} names")
    IO.puts("Inconsistent equations: x=#{bad_x}, y=#{bad_y}")
    IO.puts("Part 1 (SHOVEL): #{show(px, py, "SHOVEL")}")
    IO.puts("Part 2 (X):      #{show(px, py, "X")}")
  end

  defp count_determined(px, py) do
    px
    |> Map.keys()
    |> Enum.count(fn n -> value(px, n) != :undetermined and value(py, n) != :undetermined end)
  end

  defp show(px, py, name) do
    case {value(px, name), value(py, name)} do
      {{:ok, x}, {:ok, y}} -> "#{fmt(x)},#{fmt(y)}"
      _ -> "undetermined"
    end
  end

  defp value(pivots, name) do
    case Map.get(pivots, name) do
      {coeffs, k} when map_size(coeffs) == 1 -> {:ok, k}
      _ -> :undetermined
    end
  end

  defp fmt({n, 1}), do: Integer.to_string(n)
  defp fmt({n, d}), do: "#{n}/#{d} (~#{Float.round(n / d, 3)})"

  defp solve_axis(constraints, axis) do
    constraints
    |> Enum.map(&equation(&1, axis))
    |> Enum.reduce({%{}, 0}, fn eq, {pivots, bad} ->
      case add_equation(pivots, eq) do
        {:ok, pivots} -> {pivots, bad}
        :inconsistent -> {pivots, bad + 1}
        :redundant -> {pivots, bad}
      end
    end)
  end

  defp equation({n, {:at, x, y}}, axis) do
    {%{n => rat(1)}, rat(pick(axis, x, y))}
  end

  defp equation({n, {:offset, dx, dy, from}}, axis) do
    coeffs = %{} |> add_coef(n, rat(1)) |> add_coef(from, rat(-1))
    {coeffs, rat(pick(axis, dx, dy))}
  end

  defp equation({n, {:between, a, b}}, _axis) do
    coeffs = %{} |> add_coef(n, rat(2)) |> add_coef(a, rat(-1)) |> add_coef(b, rat(-1))
    {coeffs, rat(0)}
  end

  defp pick(0, x, _y), do: x
  defp pick(1, _x, y), do: y

  defp add_equation(pivots, {coeffs, const}) do
    {cs, k} =
      Enum.reduce(Map.keys(coeffs), {coeffs, const}, fn v, {cs, _} = acc ->
        case {Map.get(cs, v), Map.get(pivots, v)} do
          {nil, _} -> acc
          {_, nil} -> acc
          {c, prow} -> axpy(acc, c, prow)
        end
      end)

    cond do
      map_size(cs) == 0 and rzero?(k) ->
        :redundant

      map_size(cs) == 0 ->
        :inconsistent

      true ->
        v = cs |> Map.keys() |> Enum.min()
        c = Map.fetch!(cs, v)
        row = {Map.new(cs, fn {n, x} -> {n, rdiv(x, c)} end), rdiv(k, c)}

        updated =
          Map.new(pivots, fn {pv, {pcs, _} = prow} ->
            case Map.get(pcs, v) do
              nil -> {pv, prow}
              pc -> {pv, axpy(prow, pc, row)}
            end
          end)

        {:ok, Map.put(updated, v, row)}
    end
  end

  defp axpy({cs, k}, c, {pcs, pk}) do
    cs2 =
      Enum.reduce(pcs, cs, fn {name, pc}, m ->
        add_coef(m, name, rneg(rmul(c, pc)))
      end)

    {cs2, rsub(k, rmul(c, pk))}
  end

  defp add_coef(m, name, c) do
    new = radd(Map.get(m, name, {0, 1}), c)
    if rzero?(new), do: Map.delete(m, name), else: Map.put(m, name, new)
  end

  defp rat(n) when is_integer(n), do: {n, 1}

  defp rnorm({n, d}) do
    g = Integer.gcd(n, d)
    s = if d < 0, do: -1, else: 1
    {s * div(n, g), s * div(d, g)}
  end

  defp radd({a, b}, {c, d}), do: rnorm({a * d + c * b, b * d})
  defp rsub({a, b}, {c, d}), do: rnorm({a * d - c * b, b * d})
  defp rmul({a, b}, {c, d}), do: rnorm({a * c, b * d})
  defp rdiv({a, b}, {c, d}), do: rnorm({a * d, b * c})
  defp rneg({a, b}), do: {-a, b}
  defp rzero?({0, _}), do: true
  defp rzero?(_), do: false

  defp read_input(path \\ "input/lava_flows.txt") do
    path
    |> File.read!()
    |> String.trim()
  end

  defp parse_constraints(input) do
    input
    |> String.split("\n", trim: true)
    |> Enum.map(&(&1 |> String.trim() |> parse_instruction()))
  end

  defp parse_instruction(line) do
    cond do
      m = Regex.run(~r/^([A-Z]+) is at (-?\d+),(-?\d+)$/, line) ->
        [_, n, x, y] = m
        {n, {:at, String.to_integer(x), String.to_integer(y)}}

      m = Regex.run(~r/^([A-Z]+) is ([+-]?\d+),([+-]?\d+) from ([A-Z]+)$/, line) ->
        [_, n, x, y, from] = m
        {n, {:offset, String.to_integer(x), String.to_integer(y), from}}

      m = Regex.run(~r/^([A-Z]+) is between ([A-Z]+) and ([A-Z]+)$/, line) ->
        [_, n, a, b] = m
        {n, {:between, a, b}}

      true ->
        raise "Invalid instruction: #{line}"
    end
  end
end
