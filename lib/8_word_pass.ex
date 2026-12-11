defmodule AOC2026.WordPass do
  @moduledoc false

  @offset 100_000_000_000_000

  def solve() do
    {seed, start, length} = read_input() |> parse()

    IO.puts("Part 1 password: #{password(seed, start, length)}")
    IO.puts("Part 2 password: #{password(seed, start + @offset, length)}")
  end

  defp password(seed, start, length) do
    seed_len = String.length(seed)

    (start - 1)..(start - 2 + length)
    |> Enum.map_join(&letter_at(&1, seed, seed_len))
  end

  defp len_after(seed_len, n), do: seed_len + div(n * (n + 1), 2)

  defp letter_at(pos, seed, seed_len) when pos < seed_len do
    String.at(seed, pos)
  end

  defp letter_at(pos, seed, seed_len) do
    n = step_for(pos, seed_len)
    offset = pos - len_after(seed_len, n - 1)
    source = 2 * n - 2 - offset
    letter_at(source, seed, seed_len)
  end

  defp step_for(pos, seed_len) do
    d = pos - seed_len + 1
    guess = max(1, trunc((:math.sqrt(1 + 8 * d) - 1) / 2))
    adjust(guess, pos, seed_len)
  end

  defp adjust(n, pos, seed_len) do
    cond do
      n > 1 and len_after(seed_len, n - 1) > pos -> adjust(n - 1, pos, seed_len)
      len_after(seed_len, n) <= pos -> adjust(n + 1, pos, seed_len)
      true -> n
    end
  end

  defp read_input(path \\ "input/word_pass.txt") do
    path
    |> File.read!()
    |> String.trim()
  end

  @labels ["seed", "password", "start", "length"]

  defp parse(input) do
    seed =
      Regex.scan(~r/\b[A-Za-z]+\b/, input)
      |> List.flatten()
      |> Enum.find(&(String.downcase(&1) not in @labels))

    [start, length] =
      Regex.scan(~r/\d+/, input)
      |> List.flatten()
      |> Enum.map(&String.to_integer/1)

    {seed, start, length}
  end
end
