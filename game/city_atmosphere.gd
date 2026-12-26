extends RefCounted

const DIRECTORY := "res://assets/city_rebuild/"
const SNOW := 7
const PROFILES := [
	# Name, sky, horizon ink, upper sky, shadow ink, sun, rim, azimuth, elevation, energy, fog, practical lights.
	["Brooklyn Daylight", "clear-day", "#829ab5", "#355b94", "#4b435e", "#ffdfaf", "#a3cbff", 148.0, 39.0, 1.09, .00118, .22],
	["Watercolor Dawn", "gwen-watercolor", "#e1a1b0", "#5e568f", "#63466e", "#ffc3b1", "#a7add8", 112.0, 13.0, .91, .0024, .33],
	["Ember Sunset", "golden-sunset", "#777996", "#4b4788", "#403954", "#ffad6a", "#b9a9ff", 126.0, 12.0, 1.18, .00145, .45],
	["Cobalt Blue Hour", "blue-hour", "#223d65", "#152346", "#222940", "#7991bd", "#6eb9e6", 152.0, 38.0, .68, .00142, .92],
	["Neon After Rain", "neon-night", "#251f42", "#131846", "#211f3b", "#617ac5", "#f264af", 184.0, 30.0, .43, .0018, 1.28],
	["Viridian Storm", "earth42-storm", "#315e61", "#121f35", "#29463f", "#97c8b6", "#5cbdb0", 182.0, 26.0, .42, .0027, 1.02],
	["Amber Afternoon", "mumbattan-amber", "#d89160", "#578b82", "#634353", "#ffcf78", "#c5c4f2", 119.0, 25.0, 1.15, .0022, .44],
	["Midnight Snow", "blue-hour", "#566e99", "#0b1026", "#202e4d", "#91b8ed", "#c3e4ff", 129., 39., .59, .00285, 1.39],
]

static func profile(index: int) -> Array:
	return PROFILES[posmod(index, PROFILES.size())]
