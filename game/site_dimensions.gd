extends RefCounted
## 27 York property brochure, site details. Approximate parcel extents, not a survey.
## Irregular boundary and tenancy divisions remain unresolved; see docs/references/building-dimensions.md.
const FRONTAGE := 36.0 * 0.3048
const DEPTH := 104.0 * 0.3048
const ROOM_WIDTH := 14.0
const ROOM_DEPTH := 29.0
const SHELL_HEIGHT := 6.9 # Existing visual-height hypothesis, not brochure measurement.

# 1:1 human-scale club interior dimensions (calibrated from reference photos).
const CEILING_HEIGHT := 4.25
const WALL_SHIFT := (ROOM_WIDTH - 10.2) / 2.0
const SIDE_DEPTH_SHIFT := -2.0
const DECK_SPACING := 1.2
# Archived official venue tech specs; placement within the room remains provisional.
const STAGE_WIDTH := 22.0 * 0.3048
const STAGE_DEPTH := 16.0 * 0.3048
const STAGE_HEIGHT := 3.0 * 0.3048
const STAGE_FRONT := -13.875
