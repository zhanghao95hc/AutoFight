extends RefCounted

# GDD 12.3, 13. Percent pairs already include the chapter and encounter.
# The double bell escorts use extra HP. Apply elite bonuses before rounding.
const REVIVAL:=[35,35,15]
const CURRENT:="journey-0.7"
const TAG := "expedition-1.1"
const ENEMIES := [
	{"N1":[265,85], "N2A":[225,90], "N2B":[255,90], "N3":[265,100], "X":[210,95], "B":[100,100]},
	{"N1":[360,120], "N2A":[395,125], "N2B":[375,125], "N3":[395,130], "X":[400,135], "B":[322,125]},
	{"N1":[405,155], "N2A":[410,160], "N2B":[430,160], "N3":[440,165], "X":[420,165], "B":[190,155]}
]
const BOSSES := {"B01":[22500,150], "B02":[16900,120], "B02E":[16900,120], "B03":[53000,225]}
