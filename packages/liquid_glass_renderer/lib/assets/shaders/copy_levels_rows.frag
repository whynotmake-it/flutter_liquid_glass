#version 460 core

// The pass between the two passes of the levels a copy carries beside it,
// which writes the rows of the fill levels read as rows
// (copy_levels_pass.glsl).

#define LEVEL_COVER 1
#define LEVEL_ROWS 1
#include "copy_levels_pass.glsl"
