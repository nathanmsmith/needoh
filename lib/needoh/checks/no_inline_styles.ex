defmodule Needoh.Checks.NoInlineStyles do
  @moduledoc """
  Reports explicit style attributes on elements and components in inline HEEx.
  """

  use Credo.Check,
    base_priority: :normal,
    category: :warning,
    explanations: [
      check: """
      Use CSS classes instead of inline styles, including dynamic style values.
      Attribute spreads are ignored.
      """
    ]

  alias Needoh.Heex

  @doc false
  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)

    for attr <- Heex.attributes(source_file), String.downcase(attr.name, :ascii) == "style" do
      format_issue(
        ctx,
        [message: "Use CSS classes instead of inline styles.", trigger: attr.name] ++
          Heex.location(attr, attr.name_start)
      )
    end
  end
end
