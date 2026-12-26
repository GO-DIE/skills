# my-skills

Personal agent skills, public. Structured per the Agent Skills ecosystem convention:
each skill lives in `skills/<name>/` with a `SKILL.md`.

## Skills

| skill | description |
|---|---|
| [skill-manager](skills/skill-manager/SKILL.md) | Management standard for the full lifecycle of agent skills on a machine — one canonical entity in `~/.agents/skills`, symlink references into harness skill directories, official install channels respected, zero self-maintained harness knowledge. |

## Install

```bash
npx skills add GO-DIE/my-skills -g          # interactive pick
npx skills add GO-DIE/my-skills -g -s skill-manager   # specific skill
```
