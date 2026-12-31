class_name Chess
extends RefCounted
## The whole rules of chess, and an opponent who plays like a decent club amateur.
## Squares are 0x88 (rank * 16 + file, a1 = 0). Pieces: 1 pawn 2 knight 3 bishop 4 rook 5 queen 6 king; black is negative.
## A move is from | to << 7 | promotion << 14 | kind << 17   (kind: 1 double step, 2 en passant, 3 castles)

const START: String = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
const VALUE: Array[int] = [0, 100, 310, 325, 500, 900, 0]
const KNIGHT: Array[int] = [33, 31, 18, 14, -33, -31, -18, -14]
const KING: Array[int] = [1, -1, 16, -16, 17, 15, -17, -15]
const DIAG: Array[int] = [17, 15, -17, -15]
const LINE: Array[int] = [1, -1, 16, -16]
const LETTERS: String = " PNBRQK"
const BIG: int = 100000

var b: PackedInt32Array = PackedInt32Array()
var side: int = 1
## Bits: 1 white short, 2 white long, 4 black short, 8 black long.
var castle: int = 15
var ep: int = -1
var half: int = 0
var full: int = 1
var king: Array[int] = [0, 0]
var undo: Array[PackedInt32Array] = []
var seen: Array[String] = []
var moves_said: Array[String] = []
var stop: bool = false


func _init(fen: String = START) -> void:
	setup(fen)


func setup(fen: String) -> void:
	b.resize(128)
	b.fill(0)
	var p: PackedStringArray = fen.split(" ")
	var r: int = 7
	var f: int = 0
	for ch: String in p[0]:
		if ch == "/":
			r -= 1
			f = 0
		elif ch.is_valid_int():
			f += int(ch)
		else:
			var k: int = LETTERS.find(ch.to_upper())
			b[r * 16 + f] = k if ch == ch.to_upper() else -k
			if k == 6:
				king[0 if ch == "K" else 1] = r * 16 + f
			f += 1
	side = 1 if p[1] == "w" else -1
	castle = 0
	for i: int in 4:
		if "KQkq"[i] in p[2]:
			castle |= 1 << i
	ep = -1 if p[3] == "-" else square(p[3])
	half = int(p[4]) if p.size() > 4 else 0
	full = int(p[5]) if p.size() > 5 else 1
	undo.clear()
	seen = [key()]
	moves_said.clear()


static func square(s: String) -> int:
	return (int(s[1]) - 1) * 16 + s.unicode_at(0) - 97


static func name_of(sq: int) -> String:
	return char(97 + (sq & 7)) + str((sq >> 4) + 1)


func fen() -> String:
	return "%s %d %d" % [key(), half, full]


func key() -> String:
	var s: String = ""
	for r: int in range(7, -1, -1):
		var gap: int = 0
		for f: int in 8:
			var p: int = b[r * 16 + f]
			if p == 0:
				gap += 1
				continue
			if gap > 0:
				s += str(gap)
				gap = 0
			var ch: String = LETTERS[absi(p)]
			s += ch if p > 0 else ch.to_lower()
		if gap > 0:
			s += str(gap)
		if r > 0:
			s += "/"
	var c: String = ""
	for i: int in 4:
		if castle & (1 << i):
			c += "KQkq"[i]
	return "%s %s %s %s" % [s, "w" if side == 1 else "b", c if c != "" else "-", name_of(ep) if ep >= 0 else "-"]


func attacked(sq: int, by: int) -> bool:
	# Pawns hit forwards, so look back from the square.
	for d: int in [15, 17]:
		var t: int = sq - d * by
		if t & 0x88 == 0 and t >= 0 and b[t] == by:
			return true
	for d: int in KNIGHT:
		var t: int = sq + d
		if t >= 0 and t & 0x88 == 0 and b[t] == 2 * by:
			return true
	for d: int in KING:
		var t: int = sq + d
		if t >= 0 and t & 0x88 == 0 and b[t] == 6 * by:
			return true
	for d: int in DIAG:
		var t: int = sq + d
		while t >= 0 and t & 0x88 == 0:
			var p: int = b[t]
			if p != 0:
				if p == 3 * by or p == 5 * by:
					return true
				break
			t += d
	for d: int in LINE:
		var t: int = sq + d
		while t >= 0 and t & 0x88 == 0:
			var p: int = b[t]
			if p != 0:
				if p == 4 * by or p == 5 * by:
					return true
				break
			t += d
	return false


func in_check(who: int = 0) -> bool:
	var s: int = side if who == 0 else who
	return attacked(king[0 if s == 1 else 1], -s)


func pseudo(captures: bool = false) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for sq: int in 128:
		if sq & 0x88:
			continue
		var p: int = b[sq] * side
		if p <= 0:
			continue
		if p == 1:
			var last: bool = (sq >> 4) == (6 if side == 1 else 1)
			var one: int = sq + 16 * side
			if b[one] == 0 and (not captures or last):
				if last:
					for k: int in [5, 4, 3, 2]:
						out.append(sq | one << 7 | k << 14)
				else:
					out.append(sq | one << 7)
					var two: int = one + 16 * side
					if (sq >> 4) == (1 if side == 1 else 6) and b[two] == 0:
						out.append(sq | two << 7 | 1 << 17)
			for d: int in [15, 17]:
				var t: int = sq + d * side
				if t & 0x88 or t < 0:
					continue
				if b[t] * side < 0:
					if last:
						for k: int in [5, 4, 3, 2]:
							out.append(sq | t << 7 | k << 14)
					else:
						out.append(sq | t << 7)
				elif t == ep:
					out.append(sq | t << 7 | 2 << 17)
		elif p == 2 or p == 6:
			for d: int in (KNIGHT if p == 2 else KING):
				var t: int = sq + d
				if t < 0 or t & 0x88:
					continue
				var q: int = b[t] * side
				if q < 0 or (q == 0 and not captures):
					out.append(sq | t << 7)
			if p == 6 and not captures:
				_castles(sq, out)
		else:
			if p != 4:
				_slide(sq, DIAG, captures, out)
			if p != 3:
				_slide(sq, LINE, captures, out)
	return out


func _slide(sq: int, dirs: Array[int], captures: bool, out: PackedInt32Array) -> void:
	for d: int in dirs:
		var t: int = sq + d
		while t >= 0 and t & 0x88 == 0:
			var q: int = b[t] * side
			if q == 0:
				if not captures:
					out.append(sq | t << 7)
			else:
				if q < 0:
					out.append(sq | t << 7)
				break
			t += d


func _castles(sq: int, out: PackedInt32Array) -> void:
	var sh: int = 0 if side == 1 else 2
	if castle & (3 << sh) == 0 or attacked(sq, -side):
		return
	if castle & (1 << sh) and b[sq + 1] == 0 and b[sq + 2] == 0 and not attacked(sq + 1, -side):
		out.append(sq | (sq + 2) << 7 | 3 << 17)
	if castle & (2 << sh) and b[sq - 1] == 0 and b[sq - 2] == 0 and b[sq - 3] == 0 and not attacked(sq - 1, -side):
		out.append(sq | (sq - 2) << 7 | 3 << 17)


## Plays it, even if it leaves the king hanging. False if so: the caller must take it back.
func make(m: int) -> bool:
	var a: int = m & 127
	var t: int = m >> 7 & 127
	var promo: int = m >> 14 & 7
	var kind: int = m >> 17
	var p: int = b[a]
	var got: int = b[t]
	undo.append(PackedInt32Array([m, got, castle, ep, half, p]))
	b[t] = promo * side if promo > 0 else p
	b[a] = 0
	half = 0 if got != 0 or absi(p) == 1 else half + 1
	ep = -1
	if kind == 1:
		ep = a + 16 * side
	elif kind == 2:
		b[t - 16 * side] = 0
	elif kind == 3:
		var short: bool = t > a
		b[t + (-1 if short else 1)] = 4 * side
		b[t + (1 if short else -2)] = 0
	if absi(p) == 6:
		king[0 if side == 1 else 1] = t
		castle &= ~(3 if side == 1 else 12)
	if castle != 0:
		for s: int in [a, t]:
			match s:
				0: castle &= ~2
				7: castle &= ~1
				112: castle &= ~8
				119: castle &= ~4
	if side == -1:
		full += 1
	side = -side
	return not attacked(king[0 if side == -1 else 1], side)


func unmake() -> void:
	var u: PackedInt32Array = undo.pop_back()
	var a: int = u[0] & 127
	var t: int = u[0] >> 7 & 127
	var kind: int = u[0] >> 17
	side = -side
	if side == -1:
		full -= 1
	b[a] = u[5]
	b[t] = u[1]
	if kind == 2:
		b[t - 16 * side] = -side
	elif kind == 3:
		var short: bool = t > a
		b[t + (1 if short else -2)] = 4 * side
		b[t + (-1 if short else 1)] = 0
	if absi(u[5]) == 6:
		king[0 if side == 1 else 1] = a
	castle = u[2]
	ep = u[3]
	half = u[4]


func legal() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for m: int in pseudo():
		if make(m):
			out.append(m)
		unmake()
	return out


## Plays a real move: remembers the position, and writes it down.
func play(m: int) -> String:
	var s: String = san(m)
	make(m)
	if half == 0:
		seen.clear()
	seen.append(key())
	moves_said.append(s)
	return s


## "" while it goes on, otherwise "mate", "stalemate", "fifty", "three" or "bare".
func over() -> String:
	if legal().is_empty():
		return "mate" if in_check() else "stalemate"
	if half >= 100:
		return "fifty"
	if seen.count(key()) >= 3:
		return "three"
	var minor: int = 0
	for sq: int in 128:
		if sq & 0x88 == 0:
			match absi(b[sq]):
				1, 4, 5: return ""
				2, 3: minor += 1
	return "bare" if minor <= 1 else ""


func san(m: int) -> String:
	var a: int = m & 127
	var t: int = m >> 7 & 127
	var p: int = absi(b[a])
	var s: String = ""
	if m >> 17 == 3:
		s = "O-O" if t > a else "O-O-O"
	else:
		var takes: bool = b[t] != 0 or m >> 17 == 2
		if p == 1:
			s = (char(97 + (a & 7)) + "x" if takes else "") + name_of(t)
			if m >> 14 & 7:
				s += "=" + LETTERS[m >> 14 & 7]
		else:
			s = LETTERS[p]
			var same: Array[int] = []
			for o: int in legal():
				if o >> 7 & 127 == t and o & 127 != a and absi(b[o & 127]) == p:
					same.append(o & 127)
			if not same.is_empty():
				if same.all(func(x: int) -> bool: return x & 7 != a & 7):
					s += char(97 + (a & 7))
				elif same.all(func(x: int) -> bool: return x >> 4 != a >> 4):
					s += str((a >> 4) + 1)
				else:
					s += name_of(a)
			s += ("x" if takes else "") + name_of(t)
	make(m)
	if in_check():
		s += "#" if legal().is_empty() else "+"
	unmake()
	return s


func perft(d: int) -> int:
	if d == 0:
		return 1
	var n: int = 0
	for m: int in pseudo():
		if make(m):
			n += perft(d - 1)
		unmake()
	return n


# --- the opponent

## From the side to move. Material, and roughly where things like to be.
func judge() -> int:
	var s: int = 0
	var heavy: int = 0
	for sq: int in 128:
		if sq & 0x88:
			continue
		var p: int = b[sq]
		if p == 0:
			continue
		var c: int = 1 if p > 0 else -1
		var k: int = p * c
		var f: int = sq & 7
		var r: int = (sq >> 4) if c == 1 else 7 - (sq >> 4)
		var mid: int = 6 - absi(2 * f - 7) + 6 - absi(2 * r - 7)
		var v: int = VALUE[k]
		match k:
			1: v += r * r * 2 + (12 if (f == 3 or f == 4) and r >= 3 else 0) - (8 if (f == 3 or f == 4) and r == 1 else 0)
			2: v += mid * 5
			3: v += mid * 3 - (10 if r == 0 else 0)
			4: v += 20 if r == 6 else 0
			5: v += mid; heavy += 1
			6: s += c * (0 if heavy < 0 else (28 if r == 0 and (f == 6 or f == 2) else (-12 * r)))
		s += c * v
	return s * side


func _best(alpha: int, beta: int, d: int, ply: int, quiet: bool) -> int:
	if stop:
		return 0
	var check: bool = in_check()
	if d <= 0 and not check:
		var now: int = judge()
		if not quiet or now >= beta or d < -5:
			return now
		alpha = maxi(alpha, now)
	var list: PackedInt32Array = _sorted(pseudo(d <= 0 and not check))
	var any: bool = false
	for m: int in list:
		if not make(m):
			unmake()
			continue
		any = true
		var v: int = -_best(-beta, -alpha, d - 1, ply + 1, quiet)
		unmake()
		if v >= beta:
			return v
		alpha = maxi(alpha, v)
	if not any and (d > 0 or check):
		return -BIG + ply if check else 0
	return alpha


func _sorted(list: PackedInt32Array) -> PackedInt32Array:
	# Victim first, attacker second; the move itself rides in the low bits.
	var tagged: PackedInt64Array = PackedInt64Array()
	for m: int in list:
		var w: int = absi(b[m >> 7 & 127]) * 10 - (absi(b[m & 127]) if b[m >> 7 & 127] != 0 else 0) + (m >> 14 & 7) * 10
		tagged.append(-w * 1048576 + m)
	tagged.sort()
	var out: PackedInt32Array = PackedInt32Array()
	for t: int in tagged:
		out.append(posmod(t, 1048576))
	return out


## man: depth, noise (centipawns), slip (chance of not looking at the answer), luft (shuts the rook's file early), swap (likes the queens off)
func choose(man: Dictionary, r: RandomNumberGenerator) -> int:
	var list: PackedInt32Array = legal()
	var deep: int = man.get("depth", 2)
	var careless: bool = r.randf() < float(man.get("slip", 0.0))
	var noise: float = man.get("noise", 0.0)
	var top: int = -1
	var most: float = -INF
	var early: bool = full >= 2 and full <= 9
	for m: int in list:
		var trade: bool = absi(b[m >> 7 & 127]) == 5 and absi(b[m & 127]) == 5
		var luft: bool = man.get("luft", false) and early and m & 127 == (103 if side == -1 else 23) and m >> 7 & 127 == (87 if side == -1 else 39)
		make(m)
		var v: float = -float(_best(-BIG, BIG, 0 if careless else deep - 1, 1, not careless))
		if legal().is_empty() and in_check():
			v = BIG
		elif seen.count(key()) >= 2:
			v = minf(v, 0.0) if v > 0.0 else v + 40.0
		unmake()
		if absf(v) < BIG - 100:
			v += r.randfn(0.0, noise) if noise > 0.0 else 0.0
			if luft:
				v += 170.0
			# Everybody's been told this much: middle pawns first, and knights don't belong on the edge.
			if full <= 6 and man.get("luft", false):
				var k: int = absi(b[m & 127])
				var f: int = m >> 7 & 7
				if k == 2 and (f == 0 or f == 7):
					v -= 60.0
				elif k == 1 and full <= 3 and (f == 3 or f == 4):
					v += 45.0
				elif k == 5 and b[m >> 7 & 127] == 0:
					v -= 35.0
			if trade and man.get("swap", false):
				v += 90.0
		if v > most:
			most = v
			top = m
	return top
