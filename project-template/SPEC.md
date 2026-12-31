# SPEC: <project>

Written by Claude with the owner. Muse builds from it. A new version comes from Claude.

## Goal
<Who uses this, and what they can do when it is finished. Two or three sentences.>

## Not included
- <What must not be built.>

## Decisions
- **Stack:** <rust / blood / python / web, and the main libraries>
- **Data:** <tables or files, and who owns them>
- **Interfaces:** <routes, commands or screens that other parts depend on>
- **Limits:** <speed, size, number of users>

## Parts
Parts in the same wave are built at the same time, so they need nothing from each other and edit different files.

| Wave | Part | What the user gets | Needs | Files it may edit |
|---|---|---|---|---|
| 1 | `01-base` | <project starts, data tables exist, every library is installed> | nothing | `<paths>` |
| 2 | `02-login` | <user can log in> | `01-base` | `<paths>` |
| 2 | `03-catalog` | <user sees products> | `01-base` | `<paths>` |

## How each part is judged
Every part has `tests/acceptance/<part>/run.sh`. It starts the real app, uses it from outside, and exits 0 only when the part works.

### 01-base
- When <situation>, then <result the user can see>.

## Open choices Muse may make
- <Small things that are easy to change later.>
