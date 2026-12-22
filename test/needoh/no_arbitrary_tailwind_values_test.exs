defmodule Needoh.NoArbitraryTailwindValuesTest do
  use ExSpec, async: true

  alias Needoh.Checks.NoArbitraryTailwindValues

  @spec issues(String.t()) :: [Credo.Issue.t()]
  defp issues(template) do
    ~s|~H"""\n#{template}\n"""|
    |> Credo.SourceFile.parse("sample.ex")
    |> NoArbitraryTailwindValues.run([])
    |> Enum.sort_by(&{&1.line_no, &1.column})
  end

  it "reports each complete utility once, including variants and modifiers" do
    classes =
      ~w|text-[11px] stroke-[1.5] bg-[#ff0000] w-[calc(100%-1rem)] -mt-[3px]
                 md:hover:text-[14px] [&>svg]:w-[17px] bg-surface/[0.37]
                 grid-cols-[1fr_2fr] bg-[url(https://example.com/a.png)] text-[12px]/[1.4] w-[10px]!|

    template = ~s(<div class="#{Enum.join(classes, " ")}" />)
    assert Enum.map(issues(template), & &1.trigger) == classes
  end

  it "allows named and numeric utilities, arbitrary variants and incomplete values" do
    assert issues("""
           <div class="text-2xs leading-4 bg-surface/90 text-rose-600
                       [&>svg]:size-4 data-[state=open]:block group-data-[state=open]:block
                       text-[] text-[11px" />
           """) == []
  end

  it "skips interpolation without losing adjacent static classes" do
    assert [%{trigger: "text-[11px]"}] =
             issues(~S|<div class={"w-[#{width}px] text-[11px]"} />|)
  end

  it "reports properties, custom utilities and variable shorthand" do
    classes = ~w|[mask-type:luminance] hover:[--gap:2rem] custom-widget-[42px]
                 bg-(--brand) w-(--sidebar-width) text-(length:--size) bg-surface/(--alpha)|

    assert Enum.map(issues(~s|<.card class='#{Enum.join(classes, " ")}' />|), & &1.trigger) ==
             classes
  end

  it "reports the full token when any arbitrary part is static" do
    template = ~S'''
    <div class={["#{variant}:w-[10px] #{utility}-[10px]", "text-[12px]/[#{opacity}]",
                 "text-[#{size}px]/[1.4] w-[#{width}px]/[#{opacity}]"]} />
    '''

    assert Enum.map(issues(template), & &1.trigger) ==
             ~W|#{variant}:w-[10px] #{utility}-[10px] text-[12px]/[#{opacity}] text-[#{size}px]/[1.4]|
  end

  it "checks strings in class expressions and ignores unrelated attributes and comments" do
    template = ~S'''
    <!--
      <p class="text-[11px]" />
    -->
    <%!-- <p class="text-[11px]" /> --%>
    <p id="text-[11px]" title=' class="text-[11px]"' data-class="w-[1px]">
      text-[11px] class="text-[11px]"
    </p>
    <.button
      class = {classes(["p-[7px]", @width > 0 && "w-[8px]"], @extra)}
    />
    '''

    assert Enum.map(issues(template), & &1.trigger) == ["p-[7px]", "w-[8px]"]
  end

  it "locates each issue in the original Elixir source" do
    source = ~S'''
    defmodule Sample do
      def render(assigns) do
        ~H"""
        <p class="é w-[1px]" />
        """
      end
      def other(assigns), do: ~H|<p class="w-[2px]" />|
    end
    '''

    issues = source |> Credo.SourceFile.parse("sample.ex") |> NoArbitraryTailwindValues.run([])
    assert Enum.sort(Enum.map(issues, &{&1.line_no, &1.column})) == [{4, 17}, {7, 40}]
  end

  it "scans H sigils in .exs files" do
    source_file = Credo.SourceFile.parse(~S|~H"<p class='w-[1px]' />"|, "sample.exs")
    assert [%{trigger: "w-[1px]"}] = NoArbitraryTailwindValues.run(source_file, [])
  end

  it "ignores markup outside H sigils" do
    for {filename, source} <- [
          {"sample.ex", ~S|"<p class='w-[1px]' />"|},
          {"sample.heex", ~S|<p class="w-[1px]" />|}
        ] do
      assert NoArbitraryTailwindValues.run(Credo.SourceFile.parse(source, filename), []) == []
    end
  end
end
