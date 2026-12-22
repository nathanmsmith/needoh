defmodule Needoh.NoInlineStylesTest do
  use ExSpec, async: true

  alias Needoh.Checks.NoInlineStyles

  @spec issues(String.t()) :: [Credo.Issue.t()]
  defp issues(template) do
    ~s|~H"""\n#{template}\n"""|
    |> Credo.SourceFile.parse("sample.ex")
    |> NoInlineStyles.run([])
    |> Enum.sort_by(&{&1.line_no, &1.column})
  end

  it "reports literal and dynamic styles on elements and components" do
    template = ~S'''
    <div style="display: none" />
    <.button STYLE = {@style} />
    <Button.primary
      Style={"width: #{@progress}%"} />
    <svg style='fill: red' />
    '''

    assert Enum.map(issues(template), &{&1.trigger, &1.line_no, &1.column}) ==
             [{"style", 2, 6}, {"STYLE", 3, 10}, {"Style", 5, 3}, {"style", 6, 6}]
  end

  it "skips comments, text, other attributes and spreads" do
    assert issues(~S'''
           <!-- <div style="display: none" /> -->
           <%!-- <.button style={@style} /> --%>
           <div data-style="a" title=' style="b"' id={if @x > 0, do: " style='c'"}
                {%{style: "color: red"}} {@rest}>
             style="display: none"
           </div>
           ''') == []
  end

  it "locates the attribute after a multibyte character in a single-line sigil" do
    source = ~S|~H"<p title='é' style={@style} />"|

    assert [%{line_no: 1, column: 17}] =
             NoInlineStyles.run(Credo.SourceFile.parse(source, "sample.exs"), [])
  end

  it "ignores ordinary strings and standalone templates" do
    for {filename, source} <- [
          {"sample.ex", ~S|"<p style='display: none' />"|},
          {"sample.heex", ~S|<p style="display: none" />|}
        ] do
      assert NoInlineStyles.run(Credo.SourceFile.parse(source, filename), []) == []
    end
  end
end
