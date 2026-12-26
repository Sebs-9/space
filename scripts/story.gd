extends RefCounted

enum Chapter { DEPARTURE, CONTACT, PHOTOID, FOIL, FIND_ROUTE, ACCORD, RETURNED }

# Each cue is [speaker, text]. The same call sign ties the outbound and return shots together.
const LOG := ["卡尔德拉协定  /  护航日志", "虫洞那头，还有一群孩子等着我们接他们回家。"]
const FLASHES := ["观察舰  /  岑禾", "我弟弟在育苗船上。他说，看到我们就闪两下灯。"]
const QUICK_CALL := ["观察舰  /  岑禾", "育苗船会闪两下灯。我弟弟在船上。"]
const BLOCKADE := ["镜序  /  检察官米祈", "港区污染超标。潮栖舰队，立即停船！"]
const REQUEST := ["潮栖  /  护航舰", "给我们一点时间。只要星标还在，就能算出绕行的路。"]
const STRIKE := ["镜序  /  米祈", "议会用光粒摧毁了星标。我们也迷航了。"]
const DEFENSE := ["潮栖  /  撤离港", "星标失联！旧防线误判敌袭，释放了二向箔！"]
const HARBOR := ["观察舰  /  岑禾", "整个港口都被压平了……育苗船呢？"]
const SEARCH := ["潮栖  /  领航员", "用黑洞作透镜，找那两下短闪。"]
const IDENTIFIED := ["观察舰  /  岑禾", "一下……两下！是育苗船！"]
const ACCORD := ["镜序  /  米祈", "新航线污染低于限值。镜序全舰，停火放行。"]
const HOME := ["育苗船  /  私人频道", "姐，刚才那两下，你看见了吗？"]
const ANSWER := ["观察舰  /  岑禾", "看见了。欢迎回家。"]

var cue: Array = []
var opacity := 0.0
var _confirmed_at := -1.0

func select(chapter: Chapter, seconds: float, confirmed: bool, long_demo: bool) -> void:
	cue = []
	opacity = 0.0
	match chapter:
		Chapter.DEPARTURE:
			if long_demo:
				_window(LOG, seconds, 0.58, 5.76)
				_window(FLASHES, seconds, 7.08, 12.12)
			else:
				# A pilot using G can reach the gate before the second line.
				_window(QUICK_CALL, seconds, 0.12, 3.74)
				_window(LOG, seconds, 4.24, 9.05)
		Chapter.CONTACT:
			_window(BLOCKADE, seconds, 0.18, 4.33)
			if long_demo:
				_window(REQUEST, seconds, 5.05, 10.12)
		Chapter.PHOTOID:
			# The strike and foil use their own animation clocks, including in older views.
			_window(STRIKE, seconds, 2.03, 5.23)
		Chapter.FOIL:
			_window(DEFENSE, seconds, 0.78, 4.49)
			_window(HARBOR, seconds, 4.76, 7.84)
		Chapter.FIND_ROUTE:
			_search(seconds, confirmed)
		Chapter.ACCORD:
			_window(ACCORD, seconds, 0.74, 5.23)
		Chapter.RETURNED:
			_window(HOME, seconds, 0.50, 4.09)
			_window(ANSWER, seconds, 4.56, 7.52)

func _search(seconds: float, confirmed: bool) -> void:
	# Manual scans may take arbitrarily long or change targets.
	if not confirmed:
		_confirmed_at = -1.0
		_window(SEARCH, seconds, 0.0, 2.5)
		return
	if _confirmed_at < 0.0:
		_confirmed_at = seconds
	_window(IDENTIFIED, seconds - _confirmed_at, 0.12, 3.48)

func _window(line: Array, seconds: float, start: float, finish: float) -> void:
	if seconds < start or seconds >= finish:
		return
	cue = line
	opacity = smoothstep(start, start + 0.25, seconds) * (1.0 - smoothstep(finish - 0.32, finish, seconds))
