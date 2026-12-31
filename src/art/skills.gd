extends RefCounted

# GDD 16.2. Authored rows of skills.png, shared between the field and HUD.
# Resolve by action, not damage type: a burn tick is never a new cast.
enum Art { AEGIS, CLEAVE, LANCE, PLUMES, AMBUSH, BLOOM, LANTERNS, MORTAR,
	FROST, RESONANCE, BONES, REAP, SNIPE, HUSH, STITCH, CHIME, DIVE, PIT,
	SMASH, BREATH, WINGS, CRUSH, TWINS, ECHO, LIGHT, FIRE, LEAVES, SNOW,
	SHADOW, BOLT, FEATHERS, COMET, SHELL, ICICLE }

const BADGE={
	"U01":Art.AEGIS,"U02":Art.CLEAVE,"U03":Art.LANCE,"U04":Art.PLUMES,
	"U05":Art.AMBUSH,"U06":Art.BLOOM,"U07":Art.LANTERNS,"U08":Art.MORTAR,
	"U09":Art.FROST,"U10":Art.RESONANCE,"U11":Art.BONES,"U12":Art.REAP,
	"E02":Art.SNIPE,"E03":Art.AEGIS,"E04":Art.AMBUSH,"E05":Art.LANTERNS,
	"E06":Art.HUSH,"E07":Art.STITCH,"E08":Art.CHIME,"E09":Art.BONES,
	"E12":Art.LANCE,"E13":Art.DIVE,"E14":Art.PIT,"E15":Art.SMASH,
	"B01":Art.SMASH,"B02":Art.CHIME,"B02E":Art.AEGIS,"B03":Art.BREATH,
	"stab":Art.AMBUSH,"west":Art.CHIME,"wing":Art.WINGS,"smash":Art.SMASH,"breath":Art.BREATH}
const SHOTS={"U03":Art.BOLT,"U04":Art.FEATHERS,"U07":Art.COMET,"U08":Art.SHELL,
	"U09":Art.ICICLE,"E02":Art.BOLT,"E05":Art.COMET,"E12":Art.BOLT,"E14":Art.COMET}
const FLIGHT=3.
const SPAN=13.
const BUSY=11.
const BASE=26
# The field atlas starts with the same rows as the journal badges. After
# those come the five school circles, a tintable wake and a secondary hit.
const CIRCLE=Art.ICICLE+1
const TRAIL=CIRCLE+5
const ACCENT=TRAIL+1
const ROWS=ACCENT+1
const FRAMES=12
const CELL=96

static func art(id:String,branch:="") -> int:
	if id=="U02" and branch:return Art.CRUSH if branch=="A" else Art.TWINS
	if id=="U03" and branch=="B":return Art.ECHO
	return BADGE.get(id,-1)

static func spark(id:String) -> int:
	match id:
		"U07","U08","E05","E14","E15","B03":return Art.FIRE
		"U04","U06","E07":return Art.LEAVES
		"U03","U09","E02","E12":return Art.SNOW
		"U05","U11","U12","E04","E06","E09","E13":return Art.SHADOW
	return Art.LIGHT

static func hue(id:String) -> Color:
	match spark(id):
		Art.FIRE:return Color("#ffac68")
		Art.LEAVES:return Color("#92efad")
		Art.SNOW:return Color("#8ae7ff")
		Art.SHADOW:return Color("#dcacff")
	return Color("#ffda84")

static func ink(row:int) -> Color:
	match row:
		Art.BLOOM,Art.STITCH,Art.PLUMES,Art.FEATHERS:return Color("#58ffc2")
		Art.FROST,Art.LANCE,Art.ECHO,Art.TWINS,Art.BOLT,Art.ICICLE:return Color("#56daff")
		Art.BONES,Art.HUSH:return Color("#c388ff")
		Art.AMBUSH,Art.DIVE,Art.REAP:return Color("#ff64c5")
		Art.MORTAR,Art.LANTERNS,Art.COMET,Art.PIT,Art.SMASH,Art.SHELL,Art.BREATH,Art.WINGS:return Color("#ff7025")
	return Color("#ffc143")

static func life(basic:bool,skill:String,crowded:bool) -> float:
	if skill=="reflect":return 2.5
	if basic:return 3.5 if crowded else 4.
	if skill in BADGE:return BUSY if crowded else SPAN
	return 8.

static func flight(u,time:float) -> float:
	if u.act!=u.code or u.code not in SHOTS or time<=u.due-FLIGHT or time>=u.due:return -1.
	return 1.-(u.due-time)/FLIGHT
