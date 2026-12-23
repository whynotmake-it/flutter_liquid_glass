#version 460 core

// The second pass of the levels a copy carries beside it where a fill level
// is read as rows (copy_levels_pass.glsl).

#define LEVEL_COVER 0
#define LEVEL_FILL_ROWS 1
#include "copy_levels_pass.glsl"
