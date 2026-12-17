defmodule Needoh.Checks.NoAnyInSpecs do
  @moduledoc """
  A custom Credo check that disallows `any()` in typespecs.

  Flags uses of `any()` in `@spec`, `@type`, `@typep`, and `@opaque` declarations.
  Prefer concrete types or `term()` when a truly unconstrained type is needed.
  """

  use Credo.Check,
    base_priority: :normal,
    category: :warning,
    explanations: [
      check: """
      Avoid using `any()` in typespecs (@spec, @type, @typep, @opaque).

      `any()` weakens Dialyzer's ability to catch type errors and reduces the
      value of typespecs as documentation. Use a concrete type or `term()` when
      a truly unconstrained type is required.

          # preferred
          @spec run(map()) :: {:ok, Result.t()} | {:error, String.t()}
          @type callback :: (term() -> term())

          # NOT preferred
          @spec run(any()) :: any()
          @type callback :: (any() -> any())
      """
    ]

  @type_attributes [:spec, :type, :typep, :opaque]

  @doc false
  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)
    result = Credo.Code.prewalk(source_file, &walk/2, ctx)
    result.issues
  end

  @spec walk(Macro.t(), map()) :: {Macro.t(), map()}
  defp walk({:@, _, [{attr, _, _} = attribute_node]} = ast, ctx)
       when attr in @type_attributes do
    {_ast, any_metas} = Macro.prewalk(attribute_node, [], &collect_any/2)

    new_ctx =
      Enum.reduce(any_metas, ctx, fn meta, acc ->
        put_issue(acc, issue_for(acc, meta, attr))
      end)

    {ast, new_ctx}
  end

  defp walk(ast, ctx), do: {ast, ctx}

  @spec collect_any(Macro.t(), [keyword()]) :: {Macro.t(), [keyword()]}
  defp collect_any({:any, meta, []} = ast, acc), do: {ast, [meta | acc]}
  defp collect_any(ast, acc), do: {ast, acc}

  @spec issue_for(map(), keyword(), atom()) :: Credo.Issue.t()
  defp issue_for(ctx, meta, attribute_name) do
    format_issue(ctx,
      message: "Avoid `any()` in `@#{attribute_name}`. Use a concrete type or `term()` instead.",
      trigger: "any()",
      line_no: meta[:line],
      column: meta[:column]
    )
  end
end
