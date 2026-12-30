extends RefCounted

const ROLES=["guard","blade","ranger","knife","mage","priest","gunner","boss","summon"]
const NAMES=["守卫","斗士","射手","奇袭","术士","司祭","火炮","首领","衍生"]
const HERO=[0,1,2,2,3,5,4,6,4,0,5,3]
const OPPONENT=[1,2,0,3,4,4,5,4,5,3,0,6,3,4,0]
static func role(code: String) -> int:
	if code.begins_with("B"):return 7
	if code.begins_with("S"):return 8
	var index:=int(code.substr(1,2))-1
	var set_ids: Array=HERO if code.begins_with("U") else OPPONENT
	return set_ids[index] if index>=0 and index<set_ids.size() else 1

static func badge(code: String) -> int:
	# The cannon is the fighter's sculpt, not a seventh playable profession.
	return 1 if code=="U08" else role(code)
