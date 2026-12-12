class_name RoomKinds
# SAFE: standard, safe room
# VOID: the room is missing; a special fatal hazard type
# FATAL: these rooms will kill you upon entry
# HAZARD: enviornmental hazards that won't kill you
# STORY: contains required lore
# HOUSE: ending room entered through House door
# CUBE: ending room with projection cube inside
enum Kind { SAFE, VOID, FATAL, HAZARD, STORY, HOUSE, CUBE }
