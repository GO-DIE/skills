# skills

Personal agent skills, public. Structured per the Agent Skills ecosystem convention:
each skill lives in `skills/<name>/` with a `SKILL.md`.

## Skills

| skill | description |
|---|---|
| [skill-manager](skills/skill-manager/SKILL.md) | Management standard for the full lifecycle of agent skills on a machine — one canonical entity in `~/.agents/skills`, symlink references into harness skill directories, official install channels respected, zero self-maintained harness knowledge. Ships two helper scripts: a read-only doctor (spot dead links, duplicate copies, unmanaged strays) and an idempotent repair (build/fix symlinks, never overwrites a real directory). |
| [tool-onboarding-coach](skills/tool-onboarding-coach/SKILL.md) | Coach for judging and adopting a new developer tool in 2 days, reaching productivity-oriented hands-on proficiency — evidence-ledger discipline against AI hallucination, Day-1 decision memo with falsifiable conditions, Day-2 hands-on drill with acceptance gates; interactive intake, auto-generates micro-tasks when the user has none. |

## Install

```bash
# one-time machine bootstrap — anchors bare commands to global scope and symlink mode,
# so installs stop polluting project directories and stop making second copies:
npx -y skills config set -g scope global
npx -y skills config set -g mode symlink

npx skills add GO-DIE/skills -g --symlink                # interactive pick
npx skills add GO-DIE/skills -g --symlink -s skill-manager   # specific skill
```

`--symlink` is technically redundant once the bootstrap lines above are set,
but recommended on first use — it doubles as a check that the config took effect.

## License

No license file yet — treat as all-rights-reserved until one is added.
