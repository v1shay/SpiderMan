extends RefCounted
## Local -Z is travel. x = depth to front, y = lateral web pin,
## z = pin elevation, w = feet at centre of the clear passage.
const PROFILE = {
	"alley": Vector4(.12, 5., 1.65, 0.),
	"foundry": Vector4(.74, 3.4, 7.35, 5.85),
	"steam": Vector4(1.4, 3.25, 5.95, 4.55),
	"marquee": Vector4(.32, 3.76, 7.2, 5.4),
	"cinema": Vector4(.35, 4.05, 8.35, 6.65),
	"clock": Vector4(1.41, 3.1, 7.55, 5.95),
	"atrium": Vector4(3.1, 3.56, 6.4, 4.75),
	"crown": Vector4(1.2, 3.5, 8.5, 6.85),
	"exchange": Vector4(.72, 3.1, 5., 3.4),
	"relay": Vector4(.53, 3.55, 10.2, 8.4),
	"uplink": Vector4(.62, 4.4, 8.8, 7.25),
	"solar": Vector4(1.48, 3.45, 9.45, 7.55),
	"lattice": Vector4(1.44, 2.2, 6.5, 4.75),
	"bridge": Vector4(1.55, 12., 9.6, 7.65),
	"turbine": Vector4(.42, 3.4641, 16., 16.35),
	"tank": Vector4(1.13, 1.13, 4.85, 3.35),
	"jib": Vector4(.05, 7.24, 18.15, 16.45),
	"crane": Vector4(12.42, 7.34, 7.67, 3.25),
}
# Support centres, minimum support radius, envelope radius, maximum elevation.
const FOOT = {
	"foundry": Vector4(3.4, 1.27, 4.8, 13.),
	"steam": Vector4(3.25, 1.75, 4.2, 11.),
	"marquee": Vector4(3.76, 1.5, 6.2, 12.),
	"cinema": Vector4(4.05, 1.5, 6.5, 15.),
	"clock": Vector4(3.1, 1.8, 4.3, 16.),
	"atrium": Vector4(3.56, 3.45, 4.5, 11.),
	"crown": Vector4(3.5, 1.5, 5.2, 17.),
	"exchange": Vector4(3.1, 1.75, 5., 8.),
	"relay": Vector4(3.55, 1.48, 5.1, 15.),
	"uplink": Vector4(4.4, 1.72, 7.05, 14.),
	"solar": Vector4(3.45, 1.68, 4.5, 15.),
	"lattice": Vector4(2.2, 1.5, 2.7, 16.),
	"bridge": Vector4(12., 1.7, 13., 14.),
	"turbine": Vector4(0., 1.85, 6.65, 20.65),
}
const TANK_RISE := 6.4
const HUB := 14.0
const DISC := 6.5
const TURN := TAU / 3.
