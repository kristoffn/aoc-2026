defmodule AOC2026.RhytmicFactory do
  @moduledoc false

  def solve() do
    buttons = read_input() |> parse_buttons()

    IO.puts("Sum of numbers reachable in at most 3 presses: #{sum_reachable(buttons, 3)}")
    IO.puts("Sum of all reachable numbers: #{sum_reachable(buttons, :all)}")
  end

  defp sum_reachable(buttons, max_presses) do
    queue = :queue.from_list([{0, 0}])
    seen = MapSet.new([0])

    explore(queue, seen, buttons, max_presses)
    |> Enum.sum()
  end

  defp explore(queue, seen, buttons, max_presses) do
    case :queue.out(queue) do
      {:empty, _} ->
        seen

      {{:value, {value, presses}}, queue} ->
        if max_presses == :all or presses < max_presses do
          {queue, seen} =
            Enum.reduce(buttons, {queue, seen}, fn button, {q, s} ->
              next = apply_button(value, button)
              next = if next > 9999, do: value, else: next

              if MapSet.member?(s, next) do
                {q, s}
              else
                {:queue.in({next, presses + 1}, q), MapSet.put(s, next)}
              end
            end)

          explore(queue, seen, buttons, max_presses)
        else
          explore(queue, seen, buttons, max_presses)
        end
    end
  end

  defp read_input(path \\ "input/rhytmic_factory.txt") do
    path
    |> File.read!()
    |> String.trim()
  end

  defp parse_buttons(input) do
    Regex.scan(~r/\[([^\]]+)\]/, input)
    |> Enum.map(fn [_, button] -> parse_button(button) end)
  end

  defp parse_button("*" <> a), do: {:multiply, String.to_integer(a)}
  defp parse_button("/" <> a), do: {:divide, String.to_integer(a)}
  defp parse_button("oct"), do: :oct
  defp parse_button("bksp"), do: :bksp

  defp parse_button(button) do
    case String.split(button, "->") do
      [a, b] -> {:replace, a, b}
      [a] -> {:append, a}
    end
  end

  defp apply_button(value, {:append, a}) do
    if value == 0 do
      String.to_integer(a)
    else
      String.to_integer(Integer.to_string(value) <> a)
    end
  end

  defp apply_button(value, {:multiply, a}), do: value * a
  defp apply_button(value, {:divide, a}), do: div(value, a)

  defp apply_button(value, {:replace, a, b}) do
    value
    |> Integer.to_string()
    |> String.replace(a, b)
    |> String.to_integer()
  end

  defp apply_button(value, :oct) do
    value
    |> Integer.to_string(8)
    |> String.to_integer()
  end

  defp apply_button(value, :bksp) do
    digits = Integer.to_string(value)

    case String.slice(digits, 0, String.length(digits) - 1) do
      "" -> 0
      remaining -> String.to_integer(remaining)
    end
  end
end
