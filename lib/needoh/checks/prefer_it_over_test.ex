defmodule Needoh.Checks.PreferItOverTest do
  @moduledoc """
  A custom Credo check that prefers `it` over `test` in test cases.

  Since this project uses ExSpec (which provides `it`), prefer `it` for
  individual test cases for consistency.
  """

  use Credo.Check,
    base_priority: :normal,
    category: :readability,
    explanations: [
      check: """
      Prefer `it` over `test` for individual test cases.

      This project uses ExSpec, which provides `it` as an expressive
      alternative to `test`. Use `it` for consistency.

          # preferred
          it "returns the user when found" do
            ...
          end

          # NOT preferred
          test "returns the user when found" do
            ...
          end
      """
    ]

  @doc false
  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)
    result = Credo.Code.prewalk(source_file, &walk/2, ctx)
    result.issues
  end

  @spec walk(Macro.t(), map()) :: {Macro.t(), map()}
  defp walk({:test, meta, [name | _]} = ast, ctx) when is_binary(name) do
    new_ctx = put_issue(ctx, issue_for(ctx, meta))
    {ast, new_ctx}
  end

  defp walk(ast, ctx), do: {ast, ctx}

  @spec issue_for(map(), keyword()) :: Credo.Issue.t()
  defp issue_for(ctx, meta) do
    format_issue(ctx,
      message: "Prefer `it` over `test` for test cases.",
      trigger: "test",
      line_no: meta[:line],
      column: meta[:column]
    )
  end
end
