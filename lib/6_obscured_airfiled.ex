defmodule AOC2026.ObscuredAirfield do
  @moduledoc false

  @anchors %{
    1 => {47, 30},
    2 => {29, 59},
    3 => {56, 35}
  }

  @orientations [
    :identity,
    :flip_x,
    :flip_y,
    :rotate_180,
    :transpose,
    :transpose_flip_x,
    :transpose_flip_y,
    :transpose_rotate_180
  ]

  def solve() do
    graph = read_input() |> parse_connections()

    middle =
      graph
      |> Enum.map(fn {id, _neighbors} ->
        distances = bfs(graph, id)
        eccentricity = distances |> Map.values() |> Enum.max()

        {id, eccentricity}
      end)
      |> Enum.min_by(fn {_id, eccentricity} -> eccentricity end)

    {middle_id, _distance} = middle

    IO.puts("Part 1 - Middle light ID: #{middle_id}")

    coordinates = find_grid_coordinates(graph, 2026)

    IO.puts("Part 2 - Coordinates of light 2026: #{inspect(coordinates)}")
  end

  defp find_grid_coordinates(graph, target_id) do
    corners =
      graph
      |> Enum.filter(fn {_id, neighbors} -> MapSet.size(neighbors) == 2 end)
      |> Enum.map(fn {id, _neighbors} -> id end)

    [origin | other_corners] = corners

    origin_distances = bfs(graph, origin)

    diagonal =
      Enum.max_by(other_corners, fn id ->
        origin_distances[id]
      end)

    [corner_x, corner_y] = other_corners -- [diagonal]

    width = origin_distances[corner_x]
    height = origin_distances[corner_y]

    distances_x = bfs(graph, corner_x)
    distances_y = bfs(graph, corner_y)

    relative_coordinates =
      Map.new(graph, fn {id, _neighbors} ->
        d0 = origin_distances[id]
        dx = distances_x[id]
        dy = distances_y[id]

        x = div(d0 + dy - height, 2)
        y = div(d0 + dx - width, 2)

        {id, {x, y}}
      end)

    orientation =
      Enum.find(@orientations, fn orientation ->
        {x1, y1} = transform(relative_coordinates[1], orientation)

        Enum.all?([2, 3], fn id ->
          {x, y} = transform(relative_coordinates[id], orientation)

          {anchor_x, anchor_y} = @anchors[id]
          {origin_x, origin_y} = @anchors[1]

          {x - x1, y - y1} ==
            {anchor_x - origin_x, anchor_y - origin_y}
        end)
      end)

    if is_nil(orientation) do
      raise "Could not determine grid orientation"
    end

    {x1, y1} = transform(relative_coordinates[1], orientation)
    {anchor_x, anchor_y} = @anchors[1]

    offset_x = anchor_x - x1
    offset_y = anchor_y - y1

    {x, y} = transform(relative_coordinates[target_id], orientation)

    {x + offset_x, y + offset_y}
  end

  defp transform({x, y}, :identity), do: {x, y}
  defp transform({x, y}, :flip_x), do: {-x, y}
  defp transform({x, y}, :flip_y), do: {x, -y}
  defp transform({x, y}, :rotate_180), do: {-x, -y}

  defp transform({x, y}, :transpose), do: {y, x}
  defp transform({x, y}, :transpose_flip_x), do: {-y, x}
  defp transform({x, y}, :transpose_flip_y), do: {y, -x}
  defp transform({x, y}, :transpose_rotate_180), do: {-y, -x}

  defp bfs(graph, start) do
    queue = :queue.from_list([start])
    distances = %{start => 0}

    explore(queue, distances, graph)
  end

  defp explore(queue, distances, graph) do
    case :queue.out(queue) do
      {:empty, _} ->
        distances

      {{:value, current}, queue} ->
        distance = Map.fetch!(distances, current)

        {queue, distances} =
          Enum.reduce(
            Map.get(graph, current, MapSet.new()),
            {queue, distances},
            fn neighbor, {q, d} ->
              if Map.has_key?(d, neighbor) do
                {q, d}
              else
                {
                  :queue.in(neighbor, q),
                  Map.put(d, neighbor, distance + 1)
                }
              end
            end
          )

        explore(queue, distances, graph)
    end
  end

  defp read_input(path \\ "input/obscured_airfield.txt") do
    path
    |> File.read!()
    |> String.trim()
  end

  defp parse_connections(input) do
    input
    |> String.split("\n", trim: true)
    |> Enum.reduce(%{}, fn line, graph ->
      [id, neighbors] = String.split(line, "-", parts: 2)

      id = String.to_integer(id)

      neighbors =
        neighbors
        |> String.split(",", trim: true)
        |> Enum.map(&String.to_integer/1)

      graph = Map.put_new(graph, id, MapSet.new())

      Enum.reduce(neighbors, graph, fn neighbor, acc ->
        acc
        |> Map.update(id, MapSet.new([neighbor]), &MapSet.put(&1, neighbor))
        |> Map.update(neighbor, MapSet.new([id]), &MapSet.put(&1, id))
      end)
    end)
  end
end
