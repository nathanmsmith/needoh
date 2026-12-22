defmodule Needoh.Heex do
  @moduledoc false

  @type attribute :: %{
          name: String.t(),
          value: String.t(),
          name_start: non_neg_integer(),
          value_start: non_neg_integer(),
          text: String.t(),
          meta: keyword(),
          indent: integer() | nil
        }

  @spec attributes(Credo.SourceFile.t()) :: [attribute()]
  def attributes(source_file), do: Credo.Code.prewalk(source_file, &walk/2)

  @spec walk(Macro.t(), [attribute()]) :: {Macro.t(), [attribute()]}
  defp walk({:sigil_H, meta, [{:<<>>, body, [text]}, _]} = ast, acc) when is_binary(text) do
    {ast, scan(text, meta, body[:indentation]) ++ acc}
  end

  defp walk(ast, acc), do: {ast, acc}

  # Treat quoted attributes and balanced HEEx expressions as opaque while
  # finding tag boundaries, since both can contain > and nested strings.
  @literal ~S'"(?:\\.|[^"\\]++)*"'
  @value ~s"""
  (?:#{@literal}|'[^']*'|(?<expr>\\{(?:[^{}"]++|#{@literal}|(?&expr))*\\}))
  """
  @tag ~r/(?:<!--.*?-->|<%!--.*?--%>)(*SKIP)(*F)|<[\w.:](?:[^>"'{]++|#{@value})*>/sx
  @attribute ~r/(?:\s(?<name>[\w.:-]+)\s*=\s*|(?<skip>))(?<val>#{@value})(?(skip)(*SKIP)(*F))/sx
  @string ~r/#{@literal}|'[^']*'/s

  @spec scan(String.t(), keyword(), integer() | nil) :: [attribute()]
  defp scan(text, meta, indent) do
    for {tag, start} <- matches(@tag, text),
        [{key, len}, {pos, size}] <-
          Regex.scan(@attribute, tag, capture: ["name", "val"], return: :index) do
      %{
        name: binary_part(tag, key, len),
        value: binary_part(tag, pos, size),
        name_start: start + key,
        value_start: start + pos,
        text: text,
        meta: meta,
        indent: indent
      }
    end
  end

  @spec strings(attribute()) :: [{String.t(), non_neg_integer()}]
  def strings(attr) do
    for {literal, pos} <- matches(@string, attr.value) do
      {binary_part(literal, 1, byte_size(literal) - 2), attr.value_start + pos + 1}
    end
  end

  @spec matches(Regex.t(), String.t()) :: [{String.t(), integer()}]
  defp matches(regex, text) do
    for [{start, size}] <- Regex.scan(regex, text, capture: :first, return: :index) do
      {binary_part(text, start, size), start}
    end
  end

  @spec location(attribute(), non_neg_integer()) :: keyword()
  def location(%{text: text, meta: meta, indent: indent}, index) do
    prefix = binary_part(text, 0, index)
    lines = String.split(prefix, "\n")
    offset = indent || if(length(lines) == 1, do: meta[:column] + 2, else: 0)

    [
      line_no: meta[:line] + length(lines) - if(indent, do: 0, else: 1),
      column: offset + String.length(List.last(lines)) + 1
    ]
  end
end
