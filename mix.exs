defmodule IntentDecayScore.MixProject do
  use Mix.Project

  def project do
    [
      app: :intent_decay_score,
      version: "1.0.0",
      elixir: "~> 1.14",
      start_permanent: false,
      deps: [{:ex_doc, "~> 0.34", only: :dev, runtime: false}],
      docs: [main: "readme", extras: ["README.md"], source_url: "https://github.com/jaizendra-netizen/intent-decay-score", homepage_url: "https://www.onegtmlab.dev/glossary/intent-data"],
      description: "Elixir library and Mix task that scores accounts from buying signals with a half-life: each signal counts at its weight and loses half its value every N days, so fresh intent outranks old intent.",
      package: [
        licenses: ["MIT"],
        files: ~w(lib test mix.exs README.md LICENSE),
        links: %{
          "GitHub" => "https://github.com/jaizendra-netizen/intent-decay-score",
          "Website" => "https://www.onegtmlab.dev/glossary/intent-data"
        }
      ]
    ]
  end

  def application, do: [extra_applications: [:logger]]
end
