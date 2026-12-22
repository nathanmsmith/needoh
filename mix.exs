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
      aliases: aliases(),
      test_coverage: [tool: ExCoveralls],
      dialyzer: dialyzer(),
      description: "Nathan's shared Credo configuration, packaged as a Credo plugin.",
      package: package()
    ]
  end

  def cli do
    [preferred_envs: [precommit: :test, "coveralls.cobertura": :test]]
  end

  def application do
    [extra_applications: [:logger]]
  end

  defp deps do
    [
      {:credo, "~> 1.7"},
      {:credo_naming, "~> 2.1"},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:ex_spec, "~> 2.0", only: :test},
      {:excoveralls, "~> 0.18", only: :test, runtime: false}
    ]
  end

  defp dialyzer do
    [
      plt_core_path: "#{System.user_home!()}/.cache/dialyxir",
      list_unused_filters: false
    ]
  end

  defp aliases do
    [
      lint: ["compile", "credo --strict"],
      typecheck: ["dialyzer"],
      precommit: [
        "compile --warnings-as-errors",
        "deps.unlock --unused",
        "format",
        # test must run before lint: Credo's CLI starts its processes without
        # starting the :credo app, so the test run's app.start would fail.
        "test",
        "lint",
        "typecheck"
      ]
    ]
  end

  defp package do
    [
      licenses: ["MIT"],
      files: ~w(lib priv mix.exs README.md .formatter.exs)
    ]
  end
end
