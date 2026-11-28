defmodule IntentDecayScore do
  @moduledoc """
  Intent score per account with time decay (see https://www.onegtmlab.dev/glossary/intent-data).

  Each signal has a weight and an age in days. It contributes `weight * 0.5 ^ (age_days / half_life)`,
  so a signal that is one half-life old counts for half its weight. The account score is the sum.
  """

  @type signal :: %{account: String.t(), signal: String.t(), weight: number(), age_days: number()}

  @doc "Value of one signal after `age_days` with the given half-life (in days)."
  @spec decayed(number(), number(), number()) :: float()
  def decayed(weight, age_days, half_life) when half_life > 0 and age_days >= 0 do
    weight * :math.pow(0.5, age_days / half_life)
  end

  @doc "Parse CSV text with columns account, signal, weight, age_days into signal maps."
  @spec parse_csv(String.t()) :: {:ok, [signal()]} | {:error, String.t()}
  def parse_csv(text) do
    case text |> String.split(~r/\r?\n/, trim: true) |> Enum.map(&split_line/1) do
      [] ->
        {:error, "empty file"}

      [head | rows] ->
        head = Enum.map(head, &(&1 |> String.trim() |> String.downcase()))
        idx = fn name -> Enum.find_index(head, &(&1 == name)) end
        cols = Enum.map(["account", "signal", "weight", "age_days"], idx)

        if Enum.any?(cols, &is_nil/1) do
          {:error, "the CSV needs account, signal, weight and age_days columns"}
        else
          [a, s, w, d] = cols
          rows |> Enum.with_index(2) |> Enum.reduce_while({:ok, []}, fn {r, ln}, {:ok, acc} -> row(r, ln, a, s, w, d, acc) end) |> finish()
        end
    end
  end

  defp row(r, ln, a, s, w, d, acc) do
    with {wv, ""} <- Float.parse(String.trim(Enum.at(r, w, ""))),
         {dv, ""} <- Float.parse(String.trim(Enum.at(r, d, ""))),
         true <- dv >= 0 do
      {:cont, {:ok, [%{account: String.trim(Enum.at(r, a, "")), signal: String.trim(Enum.at(r, s, "")), weight: wv, age_days: dv} | acc]}}
    else
      _ -> {:halt, {:error, "line #{ln}: weight and age_days must be numbers and age_days 0 or more"}}
    end
  end

  defp finish({:ok, acc}), do: {:ok, Enum.reverse(acc)}
  defp finish(err), do: err

  defp split_line(line) do
    line |> String.split(",") |> Enum.map(&String.trim/1)
  end

  @doc "Score every account. Returns maps with account, score, signals and newest signal age, highest score first."
  @spec score([signal()], number()) :: [%{account: String.t(), score: float(), signals: pos_integer(), newest_days: number()}]
  def score(signals, half_life) do
    signals
    |> Enum.group_by(& &1.account)
    |> Enum.map(fn {acct, ss} ->
      %{
        account: acct,
        score: Enum.reduce(ss, 0.0, &(decayed(&1.weight, &1.age_days, half_life) + &2)),
        signals: length(ss),
        newest_days: ss |> Enum.map(& &1.age_days) |> Enum.min()
      }
    end)
    |> Enum.sort_by(&{-&1.score, &1.account})
  end

  @doc "Format scores as a text table."
  def format(rows) do
    header = String.pad_trailing("account", 12) <> String.pad_leading("score", 8) <> String.pad_leading("signals", 9) <> String.pad_leading("newest_days", 13) <> "\n"

    header <>
      Enum.map_join(rows, "\n", fn r ->
        String.pad_trailing(r.account, 12) <>
          String.pad_leading(:erlang.float_to_binary(r.score, decimals: 1), 8) <>
          String.pad_leading(Integer.to_string(r.signals), 9) <>
          String.pad_leading(:erlang.float_to_binary(r.newest_days * 1.0, decimals: 0), 13)
      end) <> "\n"
  end
end
