# needoh

![](./needoh.jpg)

[Nathan](https://github.com/nathanmsmith)'s Credo configuration.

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
