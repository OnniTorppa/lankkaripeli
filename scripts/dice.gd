extends RefCounted
## Arvonnan lähtöarvot. Yksin pelatessa ne ovat vapaat. Verkkopelissä kumpikin kone saa saman sarjan samassa järjestyksessä.

static var shared := 0   # 0 = vapaa arvonta


static func share(start: int) -> void:
	shared = absi(start) | 1


static func unshare() -> void:
	shared = 0


static func wake(rng: RandomNumberGenerator) -> void:
	if shared == 0:
		rng.randomize()
	else:
		rng.seed = number()


static func number() -> int:
	if shared == 0:
		return randi()
	shared = (hash([shared, "noppa"]) << 1) | 1
	return shared >> 1


## 0-1
static func part() -> float:
	return (number() % 1000003) / 1000003.0
