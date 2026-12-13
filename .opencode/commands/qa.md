---
description: Run the dedicated QA subagent against the current Slider changes.
agent: qa
---

Review the current diff and run the full QA command against the existing checkout, including uncommitted changes:

```bash
python3 tools/run_qa.py --godot /tmp/opencode/Godot_v4.8-stable_linux.x86_64
```

Add `--visual` if the change affects rendered appearance and Xvfb is available. Use the relevant seed and bot profile for reproducibility. Return concise results, failure reproduction steps, and report/log paths. Do not edit files.
