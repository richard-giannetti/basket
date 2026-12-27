# Contributing

Bug reports, fixes and ideas are welcome. This is a personal project, so replies can be slow, and I
may turn down changes that don't suit a simple list for two people.

- **Bug:** open an issue with what you did, what happened, and your iPhone and iOS version.
- **Bigger change:** open an issue first, so you don't build something I can't take.
- **Security problem:** see [SECURITY.md](SECURITY.md). Please don't open an issue.

## Making a change

1. Get the app running with the [README](README.md). You don't need an Apple or Firebase account.
2. Edit `project.yml`, never the Xcode project, which is generated and not in git.
3. Run the tests: `scripts/test.sh` for the app, `scripts/firebase-test.sh` for the server.
4. Fix any compiler warnings. If you change `firestore.rules`, add a test for it.
5. Check that your commits contain no keys, personal details or IDs of your own.
6. Open a pull request saying what changed and how you tested it. Add a screenshot for visual changes.

By contributing, you agree that your work is shared under the [MIT licence](LICENSE).

`CLAUDE.md`, `PROGRESS.md` and `.claude/` are the maintainer's notes for building with Claude Code.
The house rules in there are for the maintainer's own sessions, so you can ignore them.
