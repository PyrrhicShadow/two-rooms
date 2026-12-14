class_name RoomKinds
# SAFE: standard, safe room
# VOID: the room is missing; a special fatal hazard type
# FATAL: these rooms will kill you upon entry
# HAZARD: enviornmental hazards that won't kill you
# STORY: contains required lore
# END: game win condition room
enum Kind { SAFE, HAZARD, FATAL, VOID, STORY, END }

const BASE_WIEGHTS := {
	Kind.SAFE: 50, Kind.HAZARD: 15.0, Kind.FATAL: 10.0, Kind.VOID: 20.0, Kind.STORY: 5.0, Kind.END: 0.0
}

const PITY_THRESHOLDS := {
	Kind.SAFE: 4, Kind.HAZARD: 6, Kind.FATAL: 8, Kind.STORY: 10, Kind.END: 3
}

const PITY_MULTIPLIERS := {
	Kind.SAFE: 0.25, Kind.HAZARD: 3.0, Kind.FATAL: 3.0, Kind.STORY: 1.0, Kind.END: 1.0
}

static func is_deadly(k: Kind) -> bool: 
	return k == Kind.VOID or k == Kind.FATAL

static func door_look(dest: Kind, host: Kind) -> Kind: 
	if dest == Kind.VOID: 
		return Kind.VOID
	if host == Kind.FATAL or host == Kind.HAZARD: 
		return host
	return dest
