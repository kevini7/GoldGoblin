# Gold Goblin development

- Fetch origin and start each change on a descriptive feature/<topic> branch based on the latest origin/main.
- Open a pull request into main. Review the diff and verify GitHub Actions passes.
- For addon changes, publish a matching vX.Y.Z-betaN tag from the feature branch for in-game testing. Use a new beta number for each revision.
- Wait for the owner's explicit approval before merging through GitHub. For addon changes, confirm the owner has tested the beta in WoW Forever. Retest any runtime changes.
- For stable releases, finalize the TOC version on the feature branch, rerun checks, merge the approved PR, fast-forward local main and tag the merged main commit vX.Y.Z.
