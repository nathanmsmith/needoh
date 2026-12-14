defmodule Needoh do
  @moduledoc """
  Nathan's shared Credo configuration, packaged as a Credo plugin.

  Add the plugin to a project's `.credo.exs`:

      %{
        configs: [
          %{
            name: "default",
            plugins: [{Needoh, []}]
          }
        ]
      }

  The config in `priv/credo.exs` is registered as a default config. The
  project's `.credo.exs` is merged on top of it. Use `checks: %{extra: [...]}`
  to override individual checks. Note that `checks: %{enabled: [...]}`
  replaces the whole check list.
  """

  import Credo.Plugin

  @config_path Path.expand("../priv/credo.exs", __DIR__)
  @external_resource @config_path
  @config File.read!(@config_path)

  @doc "Credo plugin entry point: registers the shared config as a default."
  @spec init(Credo.Execution.t()) :: Credo.Execution.t()
  def init(exec), do: register_default_config(exec, @config)

  @doc "Returns the raw contents of the shared `.credo.exs` config."
  @spec config() :: String.t()
  def config, do: @config
end
