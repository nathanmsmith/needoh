defmodule Needoh.Checks.NoArbitraryTailwindValues do
  @moduledoc """
  Reports arbitrary Tailwind values, properties and modifiers in class attributes
  inside inline HEEx templates.
  """

  use Credo.Check,
    base_priority: :normal,
    category: :warning,
    explanations: [
      check: """
      Use a named utility or a value from the design scale instead of an
      arbitrary value like `text-[11px]` or `bg-surface/[0.37]`.
      Arbitrary variants such as `[&>svg]:size-4` are allowed.
      """
    ]

  alias Needoh.Heex

  @token ~r/(?:\#\{[^}]*\}|[^\s#]++|#)+/

  @doc false
  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)

    for %{name: "class"} = attr <- Heex.attributes(source_file),
        {string, pos} <- Heex.strings(attr),
        [{index, size}] <- Regex.scan(@token, string, return: :index),
        trigger = binary_part(string, index, size),
        arbitrary?(trigger) do
      format_issue(
        ctx,
        [
          message:
            "Avoid arbitrary Tailwind values in `#{trigger}`. Use a named utility or scale value instead.",
          trigger: trigger
        ] ++ Heex.location(attr, pos + index)
      )
    end
  end

  @interpolation ~r/\#\{[^}]*\}/

  # Replace interpolations with a sentinel before parsing. It is allowed in
  # the utility name or variants but disqualifies only the value containing it.
  @utility ~r"""
  \A
  (?: (?: [\w@!.*\/\x00-]++ | \[[^\s\[\]]+\] )+ : )*
  !?
  (?: [\w\x00-]+? (?: -(?<value>\[[^\[\]]+\]|\((?:[\w-]+:)?--[^()]+\)) )?
    | (?<property>\[[\w-]+:[^\[\]]+\]) )
  (?: /(?<modifier>[\w.\x00-]+|\[[^\[\]]+\]|\(--[^()]+\)) )?
  !? \z
  """x

  @spec arbitrary?(String.t()) :: boolean()
  defp arbitrary?(token) do
    token
    |> String.replace(@interpolation, <<0>>)
    |> then(&Regex.run(@utility, &1, capture: :all_but_first))
    |> List.wrap()
    |> Enum.any?(fn part ->
      String.starts_with?(part, ["[", "("]) and not String.contains?(part, <<0>>)
    end)
  end
end
