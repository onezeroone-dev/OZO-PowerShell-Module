# Decisions

Append-only. Newest at the bottom. To change a decision, add a new entry that
supersedes the old one, and note that in the old entry.

## D1: Work on branch `development` for onboarding (2026-12-04)

- **Decision:** onboarding work (agent documentation, then review, docs and
  tests) happens on the `development` branch.
- **Alternatives:** a dedicated agent branch per milestone.
- **Why:** decided by the human, 2026-12-04; the consultant checked the
  branch out before onboarding started.
- **Revisit if:** a milestone grows large enough to want its own branch.

## D2: Get-OZOUserInteractive returns False under -NonInteractive (1.8.1, 2026-12-05, awaiting the human)

- **Decision (proposed):** besides `[Environment]::UserInteractive`, check the host's own parameters (`GetCommandLineArgs()`, stopping at `-File`, `-Command`, `-EncodedCommand`, `-CommandWithArgs` or a script path) for `-NonInteractive` or an abbreviation of at least `-non`. On branch `fix-get-ozouserinteractive-noninteractive`, version 1.8.1.
- **Alternatives:** an opt-in switch that keeps the old default, which is what the project handoff rule asks for.
- **Why:** The human asked for the fix to be made directly, rather than as an issue. The documentation already promised False for a non-user-interactive session, and in a `-NonInteractive` session prompts crash anyway. The compatibility risk: a script that uses the function as a gate and is launched with `-NonInteractive` will now stop, where before it carried on. The consultant judged that correct, but it's the human's call before merging.
- **Revisit if:** the human prefers the opt-in form.
