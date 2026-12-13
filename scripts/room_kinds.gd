class_name RoomKinds
# SAFE: standard, safe room
# VOID: the room is missing; a special fatal hazard type
# FATAL: these rooms will kill you upon entry
# HAZARD: enviornmental hazards that won't kill you
# STORY: contains required lore
# HOUSE: ending room entered through House door
# CUBE: ending room with projection cube inside
enum Kind { SAFE, VOID, FATAL, HAZARD, STORY, HOUSE, CUBE }

static func is_deadly(k: Kind) -> bool: 
	return k == Kind.VOID or k == Kind.FATAL

static func door_look(dest: Kind, host: Kind) -> Kind: 
	if dest == Kind.VOID: 
		return Kind.VOID
	if host == Kind.FATAL or host == Kind.HAZARD: 
		return host
	return dest
