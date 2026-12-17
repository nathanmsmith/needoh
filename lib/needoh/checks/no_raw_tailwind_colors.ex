defmodule Needoh.Checks.NoRawTailwindColors do
  @moduledoc """
  A custom Credo check that disallows raw Tailwind palette color classes.

  Flags usages like `text-rose-600`, `bg-zinc-700`, or `border-sky-200` and
  requires semantic tokens instead (e.g. `text-error`, `bg-surface`).
  """

  use Credo.Check,
    base_priority: :normal,
    category: :warning,
    explanations: [
      check: """
      Avoid raw Tailwind palette color classes like `text-rose-600` or `bg-zinc-700`.

      This project uses semantic color tokens that support palette switching and dark
      mode automatically. Use the appropriate token instead:

          # preferred
          text-error, bg-surface, border-info-subtle-border

          # NOT preferred
          text-rose-600, bg-zinc-900, border-sky-200
      """
    ]

  @palette_colors ~w(
    slate gray zinc neutral stone red orange amber yellow lime
    green emerald teal cyan sky blue indigo violet purple fuchsia pink rose
  )

  @prefixes ~w(
    text bg border ring outline fill stroke from to via
    decoration accent caret divide shadow placeholder
  )

  @color_regex Regex.compile!(
                 "(?:#{Enum.join(@prefixes, "|")})-(?:#{Enum.join(@palette_colors, "|")})-\\d+"
               )

  @doc false
  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)

    source_file
    |> SourceFile.source()
    |> String.split("\n")
    |> Enum.with_index(1)
    |> Enum.reduce(ctx, &check_line/2)
    |> Map.get(:issues)
  end

  @spec check_line({String.t(), pos_integer()}, map()) :: map()
  defp check_line({line, line_no}, ctx) do
    if Regex.match?(~r/^\s*#/, line) do
      ctx
    else
      @color_regex
      |> Regex.scan(line, return: :index)
      |> Enum.reduce(ctx, fn [{start, length}], acc ->
        trigger = String.slice(line, start, length)
        put_issue(acc, issue_for(acc, line_no, start + 1, trigger))
      end)
    end
  end

  @spec issue_for(map(), pos_integer(), pos_integer(), String.t()) :: Credo.Issue.t()
  defp issue_for(ctx, line_no, column, trigger) do
    format_issue(ctx,
      message: "Avoid raw Tailwind color `#{trigger}`. Use a semantic token instead.",
      trigger: trigger,
      line_no: line_no,
      column: column
    )
  end
end
