extends RefCounted
## Two 1-second damage ticks, nonstacking strongest refresh, no hit/poise
## reaction. State belongs to the afflicted enemy, not to the projectile.
var ticks_left: int=0
var time_until_tick: float=1.0
var tick_damage: float=0.0

func apply(total_damage: float) -> void:
	if total_damage<=0.0:
		return
	if ticks_left<=0:
		time_until_tick=1.0
		tick_damage=0.0
	tick_damage=maxf(tick_damage,total_damage*0.5)
	ticks_left=2

func advance(delta: float) -> float:
	if ticks_left<=0:
		return 0.0
	time_until_tick-=maxf(0.0,delta)
	var damage: float=0.0
	while ticks_left>0 and time_until_tick<=0.000001:
		damage+=tick_damage
		ticks_left-=1
		time_until_tick+=1.0
	return damage
