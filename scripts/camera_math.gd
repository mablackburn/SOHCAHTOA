class_name CameraMath
## The sums behind the walking camera's moves (CameraRig). Pure, and tested.


## Something this near the line to the camera (as a part of its look) already counts in full, so the camera
## has come all the way in by the time the thing is there.
const FULL_WITHIN: float = 0.3


## How far back the camera may be, given something `off` degrees to one side of it that would stop it at
## `blocked_at`. Near the middle it counts in full, and less and less out to `spread` degrees.
static func room_beside(wanted: float, blocked_at: float, off: float, spread: float) -> float:
	if blocked_at >= wanted or off >= spread:
		return wanted
	return lerpf(blocked_at, wanted, smoothstep(spread * FULL_WITHIN, spread, off))


## Move `now` toward `goal`, starting and stopping gently, to be most of the way there after `seconds`.
## Comes out the same at any frame rate. Returns where it is (x) and how fast it's going (y), to pass back in.
static func glide(now: float, speed: float, goal: float, seconds: float, delta: float) -> Vector2:
	if seconds < 0.001:
		return Vector2(goal, 0.0)
	var rate := 4.0 / seconds
	var off := now - goal
	var push := (speed + rate * off) * delta
	var fade := exp(-rate * delta)
	return Vector2(goal + (off + push) * fade, (speed - rate * push) * fade)