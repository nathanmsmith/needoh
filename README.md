# Needoh

Nathan's Credo configuration ("Nathan's credo"), packaged as a
[Credo plugin](https://hexdocs.pm/credo/Credo.Plugin.html) so it can be shared
across projects.

It turns on strict mode, `Readability.Specs` (including `defp`), and Phoenix-aware
`ModuleDoc` ignores, and it adds `CredoNaming`'s module/filename check.

## Installation

```elixir
def deps do
  [
    {:needoh, github: "nathanmsmith/needoh", only: [:dev, :test], runtime: false}
  ]
end
```

Needoh depends on `credo` and `credo_naming`, so a project doesn't need to list them.

## Usage

```elixir
# .credo.exs
%{
  configs: [
    %{
      name: "default",
      plugins: [{Needoh, []}],
      checks: %{
        extra: [
          # project-specific overrides go here
        ]
      }
    }
  ]
}
```

### Overriding checks

The project's `.credo.exs` is merged on top of Needoh's config:

- `checks: %{extra: [...]}` adds checks or overrides individual ones. An override
  replaces that check's **whole** param list, so restate every param you want to keep.
- `checks: %{disabled: [...]}` turns off individual checks.
- `checks: %{enabled: [...]}` **replaces** Needoh's whole list. Don't use it.

Run `mix credo info --verbose` to see the merged result.

### Quokka

[Quokka](https://hex.pm/packages/quokka) reads `.credo.exs` without loading
Credo plugins, so it doesn't see Needoh's settings. If Quokka should follow a
check's params (such as `AliasUsage` or `MaxLineLength`), restate that check in
the project's `checks.extra`.
