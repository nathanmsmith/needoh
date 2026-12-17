defmodule Needoh.ChecksTest do
  use ExSpec, async: true

  import Credo.Test.Case

  alias Needoh.Checks.NoAnyInSpecs
  alias Needoh.Checks.NoRawTailwindColors
  alias Needoh.Checks.PreferItOverTest

  describe "NoAnyInSpecs" do
    it "reports any() in specs and types" do
      """
      defmodule Sample do
        @type callback :: (any() -> term())
        @spec run(any()) :: :ok
        def run(_), do: :ok
      end
      """
      |> to_source_file()
      |> run_check(NoAnyInSpecs)
      |> assert_issues(fn issues -> assert length(issues) == 2 end)
    end

    it "allows term()" do
      """
      defmodule Sample do
        @spec run(term()) :: :ok
        def run(_), do: :ok
      end
      """
      |> to_source_file()
      |> run_check(NoAnyInSpecs)
      |> refute_issues()
    end
  end

  describe "NoRawTailwindColors" do
    it "reports raw palette colors" do
      ~S'''
      defmodule Sample do
        def classes, do: "text-rose-600 bg-surface border-sky-200"
      end
      '''
      |> to_source_file()
      |> run_check(NoRawTailwindColors)
      |> assert_issues(fn issues ->
        assert issues |> Enum.map(& &1.trigger) |> Enum.sort() == [
                 "border-sky-200",
                 "text-rose-600"
               ]
      end)
    end

    it "ignores semantic tokens and comments" do
      ~S'''
      defmodule Sample do
        # text-rose-600 is not allowed here
        def classes, do: "text-error bg-surface"
      end
      '''
      |> to_source_file()
      |> run_check(NoRawTailwindColors)
      |> refute_issues()
    end
  end

  describe "PreferItOverTest" do
    it "reports test blocks" do
      ~S'''
      defmodule SampleTest do
        test "works" do
          assert true
        end
      end
      '''
      |> to_source_file()
      |> run_check(PreferItOverTest)
      |> assert_issue()
    end

    it "allows it blocks" do
      ~S'''
      defmodule SampleTest do
        it "works" do
          assert true
        end
      end
      '''
      |> to_source_file()
      |> run_check(PreferItOverTest)
      |> refute_issues()
    end
  end
end
