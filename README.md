# skills

Personal agent skills, public. Structured per the Agent Skills ecosystem convention:
each skill lives in `skills/<name>/` with a `SKILL.md`.

## Skills

| skill | description |
|---|---|
| [skill-manager](skills/skill-manager/SKILL.md) | Management standard for the full lifecycle of agent skills on a machine — one canonical entity in `~/.agents/skills`, symlink references into harness skill directories, official install channels respected, zero self-maintained harness knowledge. |
| [tool-onboarding-coach](skills/tool-onboarding-coach/SKILL.md) | Coach for judging and adopting a new developer tool in 2 days, reaching productivity-oriented hands-on proficiency — evidence-ledger discipline against AI hallucination, Day-1 decision memo with falsifiable conditions, Day-2 hands-on drill with acceptance gates; interactive intake, auto-generates micro-tasks when the user has none. |

## Install

```bash
npx skills add GO-DIE/skills -g          # interactive pick
npx skills add GO-DIE/skills -g -s skill-manager   # specific skill
```
