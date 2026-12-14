defmodule Needoh.MixProject do
  use Mix.Project

  @version "0.1.0"

  def project do
    [
      app: :needoh,
      version: @version,
      elixir: "~> 1.15",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: "Nathan's shared Credo configuration, packaged as a Credo plugin.",
      package: package()
    ]
  end

  def application do
    [extra_applications: [:logger]]
  end

  defp deps do
    [
      {:credo, "~> 1.7"},
      {:credo_naming, "~> 2.1"}
    ]
  end

  defp package do
    [
      licenses: ["MIT"],
      files: ~w(lib priv mix.exs README.md .formatter.exs)
    ]
  end
end
