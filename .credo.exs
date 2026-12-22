# Needoh lints itself with its own shared config.
%{
  configs: [
    %{
      name: "default",
      plugins: [{Needoh, []}],
      checks: %{
        extra: [
          # The check's docs and tests use raw Tailwind colors as examples.
          {Needoh.Checks.NoRawTailwindColors,
           [
             files: %{
               excluded: [
                 "lib/needoh/checks/no_raw_tailwind_colors.ex",
                 "test/needoh/checks_test.exs",
                 "test/needoh/no_arbitrary_tailwind_values_test.exs"
               ]
             }
           ]}
        ]
      }
    }
  ]
}
