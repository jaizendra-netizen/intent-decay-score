defmodule Mix.Tasks.Intent.Decay do
  @shortdoc "Score accounts from a signals CSV with time decay"
  @moduledoc """
  Usage: `mix intent.decay signals.csv --half-life 14`

  The CSV needs account, signal, weight and age_days columns. `--half-life` is the number of days after which a signal counts for half (default 14).
  More: https://www.onegtmlab.dev/glossary/intent-data
  """
  use Mix.Task

  @impl true
  def run(args) do
    {opts, files, invalid} = OptionParser.parse(args, strict: [half_life: :float])

    if invalid != [] or length(files) != 1 or (opts[:half_life] != nil and opts[:half_life] <= 0) do
      Mix.shell().error("usage: mix intent.decay signals.csv [--half-life 14]")
      exit({:shutdown, 2})
    end

    with {:ok, text} <- File.read(hd(files)),
         {:ok, signals} <- IntentDecayScore.parse_csv(text) do
      signals |> IntentDecayScore.score(opts[:half_life] || 14.0) |> IntentDecayScore.format() |> Mix.shell().info()
    else
      {:error, :enoent} -> Mix.shell().error("error: cannot read #{hd(files)}"); exit({:shutdown, 1})
      {:error, msg} -> Mix.shell().error("error: " <> to_string(msg)); exit({:shutdown, 1})
    end
  end
end
