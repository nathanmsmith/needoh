defmodule Needoh.Checks.NoArbitraryTailwindValues do
  @moduledoc """
  Reports arbitrary Tailwind values, properties and modifiers in class attributes
  inside inline HEEx templates in `.ex` files.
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

  @impl true
  def run(%SourceFile{} = file, params) do
    if Path.extname(file.filename) == ".ex" do
      ctx = Context.build(file, params, __MODULE__)
      Credo.Code.prewalk(file, &visit/2, ctx).issues
    else
      []
    end
  end

  @spec visit(Macro.t(), map()) :: {Macro.t(), map()}
  defp visit({:sigil_H, meta, [{:<<>>, body, [text]}, _]} = ast, ctx) when is_binary(text) do
    {ast, put_issue(ctx, scan(text, meta, body[:indentation], ctx))}
  end

  defp visit(ast, ctx), do: {ast, ctx}

  # Treat quoted attributes and balanced HEEx expressions as opaque while
  # finding tag boundaries, since both can contain > and nested strings.
  @literal ~S'"(?:\\.|[^"\\]++)*"'
  @value ~s"""
  (?:#{@literal}|'[^']*'|(?<expr>\\{(?:[^{}"]++|#{@literal}|(?&expr))*\\}))
  """
  @tag ~r/(?:<!--.*?-->|<%!--.*?--%>)(*SKIP)(*F)|<[\w.:](?:[^>"'{]++|#{@value})*>/sx
  @attribute ~r/(?:\sclass\s*=\s*\K|(?<skip>))#{@value}(?(skip)(*SKIP)(*F))/sx
  @string ~r/#{@literal}|'[^']*'/s
  @token ~r/(?:\#\{[^}]*\}|[^\s#]++|#)+/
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

  @spec scan(String.t(), keyword(), integer() | nil, map()) :: [Credo.Issue.t()]
  defp scan(text, meta, indent, ctx) do
    for {tag, start} <- matches(@tag, text),
        {value, attr} <- matches(@attribute, tag),
        {literal, pos} <- matches(@string, value),
        {trigger, index} <- matches(@token, binary_part(literal, 1, byte_size(literal) - 2)),
        arbitrary?(trigger) do
      prefix = binary_part(text, 0, start + attr + pos + index + 1)
      issue(ctx, trigger, prefix, meta, indent)
    end
  end

  @spec matches(Regex.t(), String.t()) :: [{String.t(), integer()}]
  defp matches(regex, text) do
    for [{start, size}] <- Regex.scan(regex, text, capture: :first, return: :index) do
      {binary_part(text, start, size), start}
    end
  end

  @spec issue(map(), String.t(), String.t(), keyword(), integer() | nil) :: Credo.Issue.t()
  defp issue(ctx, trigger, prefix, meta, indent) do
    lines = String.split(prefix, "\n")
    offset = indent || if(length(lines) == 1, do: meta[:column] + 2, else: 0)

    format_issue(ctx,
      message:
        "Avoid arbitrary Tailwind values in `#{trigger}`. Use a named utility or scale value instead.",
      trigger: trigger,
      line_no: meta[:line] + length(lines) - if(indent, do: 0, else: 1),
      column: offset + String.length(List.last(lines)) + 1
    )
  end
end
