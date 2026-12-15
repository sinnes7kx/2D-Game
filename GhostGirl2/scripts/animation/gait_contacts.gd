extends RefCounted
## Pure weighted gait math; pose coordinate survives a change of row weights.
## Contact frames are art guides, not collision or damage data.
const EPS: float = 0.0000001
const MAX_EVENTS: int = 4

static func boundaries(weights: Array[float]) -> PackedFloat64Array:
	var result := PackedFloat64Array([0.0])
	if weights.size()!=8:
		return PackedFloat64Array()
	var total: float=0.0
	for weight in weights:
		if not is_finite(weight) or weight<=0.0:
			return PackedFloat64Array()
		total+=weight
		result.append(total)
	if not is_finite(total) or total<=0.0:
		return PackedFloat64Array()
	for i in range(result.size()):
		result[i]/=total
	return result

static func valid_boundaries(prefix: PackedFloat64Array) -> bool:
	if prefix.size()!=9 or not is_zero_approx(prefix[0]) or not is_equal_approx(prefix[8],1.0):
		return false
	for i in range(8):
		if not is_finite(prefix[i]) or not is_finite(prefix[i+1]) or prefix[i+1]<=prefix[i]:
			return false
	return true

static func pose_at(phase: float,prefix: PackedFloat64Array) -> float:
	if not valid_boundaries(prefix) or not is_finite(phase):
		return 0.0
	var normalized: float=fposmod(phase,1.0)
	for i in range(8):
		if normalized<prefix[i+1] or i==7:
			return float(i)+clampf((normalized-prefix[i])/(prefix[i+1]-prefix[i]),0.0,1.0)
	return 0.0

static func phase_at(pose: float,prefix: PackedFloat64Array) -> float:
	if not valid_boundaries(prefix) or not is_finite(pose):
		return 0.0
	var normalized: float=fposmod(pose,8.0)
	var index: int=floori(normalized)
	return lerpf(prefix[index],prefix[index+1],normalized-float(index))

# Preserve contact identity and time within each support pose when
# changing between independently authored gait rows.
static func valid_contact_frames(pair: Vector2i) -> bool:
	return pair.x>=0 and pair.y<=7 and pair.x<pair.y

static func remap_pose(pose: float,source_pair: Vector2i,target_pair: Vector2i) -> float:
	if not is_finite(pose):
		return 0.0
	if not valid_contact_frames(source_pair) or not valid_contact_frames(target_pair) or source_pair==target_pair:
		return fposmod(pose,8.0)
	var offset: float=fposmod(pose-float(source_pair.x),8.0)
	var source_split: float=float(source_pair.y-source_pair.x)
	var target_split: float=float(target_pair.y-target_pair.x)
	var second: bool=offset>=source_split
	var source_length: float=8.0-source_split if second else source_split
	var target_length: float=8.0-target_split if second else target_split
	var local: float=offset-source_split if second else offset
	# Adjacent beats use proportional mapping to avoid a zero-length gap.
	# Otherwise preserve both edges of the contact cell.
	var mapped: float
	if source_length<=1.0 or target_length<=1.0:
		mapped=local/source_length*target_length
	elif local<1.0:
		mapped=local
	else:
		mapped=1.0+(local-1.0)/(source_length-1.0)*(target_length-1.0)
	return fposmod(float(target_pair.y if second else target_pair.x)+mapped,8.0)

# Ordered arrivals during this physics step. Fractions place world feedback
# along the collision-resolved movement segment. Cap pathological steps.
static func events(phase: float,advance: float,prefix: PackedFloat64Array,contact_frames: Vector2i=Vector2i(0,4)) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	if not valid_boundaries(prefix) or not is_finite(phase) or not is_finite(advance) or absf(advance)<=EPS:
		return result
	if not valid_contact_frames(contact_frames):
		return result
	var start: float=fposmod(phase,1.0)
	var finish: float=start+advance
	if not is_finite(finish):
		return result
	for foot in range(2):
		var frame: int=contact_frames[foot]
		var beat: float=prefix[frame if advance>0.0 else frame+1]
		var boundary: float
		if advance>0.0:
			boundary=beat+floorf(start-beat+EPS)+1.0
		else:
			boundary=beat+ceilf(start-beat-EPS)-1.0
		for i in range(MAX_EVENTS):
			if (advance>0.0 and boundary>finish+EPS) or (advance<0.0 and boundary<finish-EPS):
				break
			result.append({"frame":frame,"side":-1.0 if foot==0 else 1.0,"fraction":clampf((boundary-start)/advance,0.0,1.0)})
			boundary+=1.0 if advance>0.0 else -1.0
	result.sort_custom(func(left: Dictionary,right: Dictionary)->bool: return float(left["fraction"])<float(right["fraction"]))
	if result.size()>MAX_EVENTS:
		result.resize(MAX_EVENTS)
	return result
