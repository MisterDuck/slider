# Integrated jungle scenery

User requested less square-looking blockers and a more natural perimeter after reviewing the organic ground. This pass removes flat backing colors from existing standalone obstacles, paired obstacles, border panels and corners (38,774 pixels removed, matching alpha in both color states). The resulting foliage atlas is 512×384; original art and palettes remain available. Layout: standalone y=0, pairs y=64, perimeter y=192, corners y=320.

The same continuous organic ground material is drawn underneath blocked cells. Its center remains darker and shaded, while its edges blend toward the neighboring floor's dormant/restored state. Existing foliage, stone and root shapes render above this substrate. At true outer map edges, backing and foliage soften into the ambient jungle. The rigid green rectangle frame is removed; the backdrop fills the canvas behind the board. The scrolling viewport still clips normally. Existing foliage silhouettes are retained, rather than redrawing every plant.

No map, collision, objective count, timer, movement, HUD, player art or restoration-rule changes. Blocked cells remain blocked even if their outer shading resembles floor. Review collision clarity and local performance; the new textures are cached by cell, neighboring fade and scenery state.

Set USE_INTEGRATED_SCENERY false in scripts/graybox.gd to compare the previous appearance. After Godot imports the atlas, run tests/jungle_integrated_smoke.gd and previous smoke tests. Runtime compile/import, tests and in-game appearance remain unverified; no Godot executable available during authoring.
