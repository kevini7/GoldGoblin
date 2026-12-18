# Gold Goblin development

- Fetch origin and start each change on a descriptive feature/<topic> branch based on the latest origin/main.
- Commit and push changes on the feature branch. Never push directly to main.
- Open a pull request targeting main. Review the diff and wait for the GitHub Actions build to pass before merging through GitHub.
- After merging, fast-forward the local main branch. Create release tags from merged commits on main.
