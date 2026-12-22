# Prevent arbitrary Tailwind values in Needoh

Add `Needoh.Checks.NoArbitraryTailwindValues` to Needoh’s default Credo checks. Report each literal utility that supplies its own value in square brackets so developers can replace it with a named utility or define a reusable theme token.

For example, Phinney Weather already defines `--text-2xs: 0.6875rem`. Its temperature chart can use `text-2xs` wherever it uses `text-[11px]`. Keep the check independent of any consumer’s theme.

## First release

Check complete, whitespace-delimited class tokens in Elixir strings and heredocs in files Credo already analyzes. Count string boundaries as token boundaries. This includes class lists, conditional expressions and helper functions. A standalone token in ordinary prose such as `"Avoid text-[11px] here"` also triggers a warning because the check cannot infer how a string will be used.

In inline `~H` templates, check quoted `class` attributes and literal strings in class expressions, including lists and conditionals. Ignore rendered prose, unrelated attributes and comments. Keep arbitrary variants available for selectors and state.

| Input | Expected result |
| --- | --- |
| `text-[11px] stroke-[1.5]` | Report two issues |
| `bg-[#ff0000]`, `w-[calc(100%-1rem)]`, `-mt-[3px]` | Report each utility |
| `md:hover:text-[14px]`, `[&>svg]:w-[17px]` | Report the full class including variants |
| `bg-surface/[0.37]` | Report the arbitrary opacity modifier |
| `grid-cols-[1fr_2fr]`, `bg-[url(https://example.com/a.png)]` | Report each full utility |
| `text-[12px]/[1.4]` | Report once for the whole class |
| `w-[10px]!` | Include the important suffix in the trigger |
| `text-2xs leading-4 bg-surface/90` | Allow named and numeric utilities |
| `[&>svg]:size-4`, `data-[state=open]:block`, `group-data-[state=open]:block` | Allow arbitrary variants |
| `"w-[#{width}px] text-[11px]"` | Report only `text-[11px]` |
| `text-[]`, `text-[11px` | Ignore empty or incomplete values |
| `<!-- text-[11px] -->`, `<%!-- text-[11px] --%>` in `~H` | Ignore HTML and HEEx comments |
| `text-rose-600` | Leave palette enforcement to `NoRawTailwindColors` |

Limit this release to bracketed utility values and modifiers. Leave arbitrary properties such as `[mask-type:luminance]`, parenthesized CSS variable shorthand and dynamically constructed classes for separate decisions. Standalone HEEx, JavaScript and TypeScript files are outside this check’s scope.

## Implementation in the Needoh repository

1. Add failing examples in `test/needoh/checks_test.exs` using the existing ExSpec and `Credo.Test.Case` helpers. Cover the table above in plain strings and realistic multiline `~H` examples, including `class={["text-[11px]", "leading-4"]}`.
2. Create `lib/needoh/checks/no_arbitrary_tailwind_values.ex`. Follow `NoRawTailwindColors` for Credo context handling, normal priority and the warning category. Keep both checks independently configurable.
3. Extract literal spans from the original source. Use Elixir parsing with column and token metadata and a literal encoder to locate strings and sigils. Skip Elixir comments, `@doc`, `@moduledoc` and `@typedoc`. For `~H`, track comments, quoted attributes and balanced expression braces, then inspect strings inside class expressions. Preserve source offsets through escapes and heredoc indentation. Never evaluate expressions.
4. Tokenize each span separately. Skip a token touching interpolation and resume at the next whitespace boundary. Track bracket depth and escapes so only top-level colons separate variants. Inspect the final utility for a balanced, nonempty `-[…]` value or `/[…]` modifier, accounting for an optional trailing `!`. Require a utility name and a complete token match.
5. Emit one issue per occurrence with the complete class as the trigger and its one-based line and column. Convert byte offsets to source columns correctly when non-ASCII text precedes a match. Use a message such as “Replace `text-[11px]` with a named Tailwind utility or define a theme token.”
6. Register `{Needoh.Checks.NoArbitraryTailwindValues, []}` beside the palette check in `priv/credo.exs`. Extend the plugin-loading test in `test/needoh_test.exs` to assert that the merged config enables the check.
7. Run Needoh’s own strict Credo checks against the examples and fixtures. If intentional examples trigger warnings, follow the palette check’s per-check exclusion pattern in the repository’s `.credo.exs`. Limit exclusions to affected files and keep them out of the shared `priv/credo.exs`.
8. Update `README.md` with the scope, examples, and a tested Credo suppression for a deliberate exception. Call out the new default warning for projects upgrading Needoh.

## Verification and rollout

- Assert exact triggers and positions for repeated classes on one line, Unicode and escapes before a match, and indented multiline templates. Test ordinary prose in Elixir strings, interpolated tokens, and quoted and expression-based class attributes. Include negative tests for comments, docs, ordinary Elixir list access, unrelated HEEx attributes, rendered text and incomplete brackets.
- Run `mix format --check-formatted` and `mix precommit` in Needoh. The latter includes compilation with warnings as errors, tests, strict Credo and Dialyzer.
- Verify the installed plugin with `mix credo --strict` in a consumer. Confirm an offending class fails the check, the documented suppression leaves a nearby violation visible, and replacing the classes clears the warnings.
- In Phinney Weather, expect two `text-[11px]` findings in the temperature chart axes and one `stroke-[1.5]` finding in the wind rose needle. Investigate any additional findings before enabling the update.
- In a separate consumer change, replace both font sizes with `text-2xs`. Preserve the needle’s stroke width with a named utility or a narrow documented exception. Update the pinned Needoh revision and run `mix precommit`.
