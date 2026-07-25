# Shortcuts compatibility for .ptk

Recipes below use only stock Shortcuts actions — no other app or extension
required.

## Shortcut: "New [FILENAME].ptk"
1. *Ask for Input* — Text — "Filename" → `Filename`
2. *Ask for Input* — Number — "Percent" → `Percent`
3. *Ask for Input* — Text — "Description" → `Description`
4. *Text* —
   ```
   <stage1>
   <loaderPercentage>[Percent]%</loaderPercentage>
   <description>[Description]</description>
   </stage1>
   <end>
   ```
5. *Save File* — overwrite: On — name: `[Filename].ptk` — destination:
   wherever PercentTrack is watching

## Shortcut: "Add Stage to [FILENAME].ptk"
1. *Ask for Input* — Text — "Filename"
2. *Get File* for `[Filename].ptk` at the watched location → file contents
3. *Match Text* — regex `<stage(\d+)>` against the file contents →
   matches
4. *Count Items* of the matches
5. *Calculate* — matches count + 1 → `NextStage`
6. *Replace Text* — Find `<end>` (plain text, not regex) in the file
   contents, Replace With: nothing → trimmed result is `Body`
7. *Ask for Input* — Number — "Percent"
8. *Ask for Input* — Text — "Description"
9. *Text* —
   ```
   [Body]
   <stage[NextStage]>
   <loaderPercentage>[Percent]%</loaderPercentage>
   <description>[Description]</description>
   </stage[NextStage]>
   <end>
   ```
10. *Save File* — overwrite: On — same name/path as step 2

## Notes
- Turn off "Show Errors" on the *Get File* step in the "Add Stage" shortcut
  so a missing file fails gracefully — route that failure case to the
  "New" shortcut instead of the append logic.
- Descriptions don't need escaping here since this is plain text, not JSON.
