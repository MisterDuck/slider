# Contributor / OpenCode instructions

Read [docs/GAME_SPEC.md](docs/GAME_SPEC.md) first: it is the authoritative design consolidated through decision 158. Read [docs/IMPLEMENTATION.md](docs/IMPLEMENTATION.md) second: it audits the existing prototype and provides ordered tasks and acceptance gates. README describes actual committed graybox behavior, not the target. Older docs and art/chameleon/PLAN.md are historical decisions/research; later approved rules supersede old ones.

- Inspect git status and existing implementation before edits; preserve user work. Extend the prototype rather than rebuild it. Start with baseline tests, then the next incomplete roadmap task. Keep commits focused and update roadmap status with evidence.
- Do not reintroduce scoring, fixed pickups, breakable walls/wall breaker, laser, bosses, automatic campaign saves or unpainting. Preserve approved constants and mechanics. Document reversible defaults for open implementation details, ask only for major design changes.
- Do not claim tests were run or features completed unless verified. Existing five smoke scripts are listed in the roadmap and README. Revise obsolete assertions when the relevant rules change and retain valid coverage.
- Keep generated mode restricted to certified mechanics until verification supports more. Do not equate static connectivity with dynamic solvability.
- Current chameleon is a rejected draft. Art task: design and review single top-down pixel poses at actual gameplay scale before building all eight directions/frames. Keep logical collision independent of artwork. Do not polish the rejected sprite or integrate the superseded forest/splash/score-crystal art as production assets.
- Use original art, audio and layouts; maintain provenance. No copied source game assets.
