defmodule NeedohTest do
  use ExUnit.Case, async: true

  defp default_config do
    {config, _binding} = Code.eval_string(Needoh.config())
    Enum.find(config.configs, &(&1.name == "default"))
  end

  test "the shared config defines a default config with enabled and disabled checks" do
    config = default_config()

    assert config.strict == true
    assert is_list(config.checks.enabled)
    assert is_list(config.checks.disabled)
  end

  test "every referenced check module exists" do
    %{checks: %{enabled: enabled, disabled: disabled}} = default_config()

    missing =
      for {check, _params} <- enabled ++ disabled,
          not Code.ensure_loaded?(check),
          do: check

    assert missing == [], "unknown Credo checks: #{inspect(missing)}"
  end

  test "Credo loads the config through the plugin" do
    exec =
      Credo.Execution.build()
      |> Map.put(:initializing_plugin, Needoh)
      |> Needoh.init()

    assert {:ok, config} = Credo.ConfigFile.read_or_default(exec, File.cwd!())

    assert {CredoNaming.Check.Consistency.ModuleFilename, _} =
             List.keyfind(config.checks.enabled, CredoNaming.Check.Consistency.ModuleFilename, 0)
  end
end
