// How everything in the world moves and reacts, as compiled code.
//
// world.gd owns everything: the cells, and every number you'd want to tweak (it sends
// them here once, with SandCore.rules). This file only does the heavy work each tick.
// After changing it, close the game and run build.bat.

#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "gdextension_interface.h"

enum { EMPTY, STONE, SAND, WATER, WET, BIRD, GLASS,
	ROCK,     // soft sandstone: solid, but a blast breaks it
	WOOD,     // solid, burns
	OIL,      // floats on water, burns
	FIRE, LAVA,
	AETHER,   // the mages' magic: a liquid that falls up
	STEAM, VINE,
	MELT,     // molten glass, on its way to being GLASS
	OBSIDIAN, // lava that met water: a hard black crust
	KINDS };
enum { UNSURE, ASLEEP, RESTLESS };

// The same order as RULES in world.gd.
enum {
	PATCH, REST, SOAK_PER_TICK, SOAK_DEPTH, GRAINS_PER_DROP, PACE_1, PACE_2, PACE_3,
	SPLASH_FALL, SAND_SPLASH, WATER_SPLASH, TUMBLE, TUMBLE_MAX, SINK,
	MUD_CLIFF, MUD_SLUMP, OOZE_CLIFF, OOZE_SLUMP,
	WATER_REACH, WATER_SPEED, STREAM_WIDTH, LEVEL_RATE,
	LEDGE_MAX, CLUMP_MAX, SLIP_TICKS, SLIP_TICKS_STOOD, SPLAT_SEARCH, SPLAT_CHOICES,
	PLAYER_W, PLAYER_H, RULE_COUNT
};
static double rule[RULE_COUNT];
#define R(name) ((int)rule[name])

// The same order as the State enum in world.gd.
enum { S_W, S_H, S_FLIP, S_FRESH, S_NOW, S_TICKS, S_X, S_Y, S_FLYING, S_HOPS, STATE_COUNT };
enum { MOST_FLYING = 300, HOP_SIZE = 5 };   // a hop is: kind, x, y, speed x, speed y

// --- Godot's own functions ---
// These numbers are Godot's fingerprints for the functions (from extension_api.json).
enum { HASH_RANDI = 701202648, HASH_RANDF = 2086227845, HASH_RANDF_RANGE = 92296394 };
#define HASH_SIZE 3173160232LL
static GDExtensionInterfacePackedByteArrayOperatorIndex byte_at;
static GDExtensionInterfacePackedInt32ArrayOperatorIndex int_at;
static GDExtensionInterfacePackedFloat32ArrayOperatorIndex float_at;
static GDExtensionInterfacePackedFloat64ArrayOperatorIndex double_at;
static GDExtensionInterfacePrintError print_error;
static GDExtensionPtrUtilityFunction gd_randf, gd_randi, gd_randf_range;
static GDExtensionPtrBuiltInMethod size_of[GDEXTENSION_VARIANT_TYPE_VARIANT_MAX];
static GDExtensionVariantGetInternalPtrFunc inside[GDEXTENSION_VARIANT_TYPE_VARIANT_MAX];
static GDExtensionVariantFromTypeConstructorFunc variant_from_int;
static GDExtensionInterfaceVariantGetType variant_type;
static GDExtensionInterfaceVariantNewNil variant_nil;

// Godot's dice, so a seed gives the same sand every time.
static double randf(void) {
	double r = 0.0;
	gd_randf(&r, NULL, 0);
	return r;
}

static int64_t randi(void) {
	int64_t r = 0;
	gd_randi(&r, NULL, 0);
	return r;
}

static double randf_range(double from, double to) {
	double r = 0.0;
	const GDExtensionConstTypePtr args[2] = { &from, &to };
	gd_randf_range(&r, args, 2);
	return r;
}

// --- The room being worked on ---
static uint8_t *cells, *fall, *awake_busy, *loud, *still, *before;
static int32_t *awake, *anchored;   // anchored: which wall (its x) holds this wet cell, or -1
static int W, H, N;
static const int32_t *veils;
static int veil_count;
static int32_t *state;
static float *hops;

// Scratch space, as big as the biggest room so far.
static int room_for = 0;
static int *hanging, *clump, *queue, *walls, *tops, *pooled;
static int *pool_of, *strip_first, *strip_last, *strip_top, *strip_tops, *pool_next, *pool_last;
static int *seen, *edges, *own;     // a cell is marked if it holds the latest mark
static int hanging_count, mark = 0;

static int make_room(int n) {
	if (n <= room_for) return 1;
	int **all[] = { &hanging, &clump, &queue, &walls, &tops, &pooled, &pool_of, &strip_first,
		&strip_last, &strip_top, &strip_tops, &pool_next, &pool_last, &seen, &edges, &own };
	for (size_t k = 0; k < sizeof all / sizeof *all; k++) {
		int *bigger = realloc(*all[k], (size_t)(n + 16) * sizeof(int));
		if (!bigger) return 0;
		*all[k] = bigger;
	}
	room_for = n;
	memset(seen, 0, (size_t)(n + 16) * sizeof(int));
	memset(edges, 0, (size_t)(n + 16) * sizeof(int));
	memset(own, 0, (size_t)(n + 16) * sizeof(int));
	mark = 0;
	return 1;
}

// Every mark is a new number, so nothing has to be wiped in between.
static int new_mark(void) {
	if (mark == INT32_MAX) {
		memset(seen, 0, (size_t)room_for * sizeof(int));
		memset(edges, 0, (size_t)room_for * sizeof(int));
		memset(own, 0, (size_t)room_for * sizeof(int));
		mark = 0;
	}
	return ++mark;
}

static inline int mini(int a, int b) { return a < b ? a : b; }
static inline int maxi(int a, int b) { return a > b ? a : b; }

// Outside the room counts as stone, so nothing can ever leave it.
static inline int at(int i) { return (unsigned)i < (unsigned)N ? cells[i] : STONE; }
static inline int thin(int m) { return m == WATER || m == OIL || m == AETHER || m == STEAM || m == FIRE; }
static inline int is_open(int i) { int m = at(i); return m == EMPTY || thin(m); }
static inline int is_grain(int i) { int m = at(i); return m == SAND || m == WET; }
static inline int is_hard(int i) { int m = at(i); return m == STONE || m == GLASS || m == ROCK || m == WOOD || m == OBSIDIAN; }
static inline int is_fuel(int m) { return m == WOOD || m == OIL || m == VINE; }
static inline int anchor(int i) { return (unsigned)i < (unsigned)N ? anchored[i] : -1; }

static inline int touches_grain(int i) {
	return is_grain(i + W) || is_grain(i - 1) || is_grain(i + 1) || is_grain(i - W);
}

static inline void swap(int a, int b) {
	if ((unsigned)a >= (unsigned)N || (unsigned)b >= (unsigned)N) return;
	uint8_t t = cells[a];
	cells[a] = cells[b];
	cells[b] = t;
}

static inline void set_fall(int i, int far) {
	if ((unsigned)i < (unsigned)N) fall[i] = (uint8_t)far;
}

static inline int pace_after(int fell) {
	return 1 + (fell >= R(PACE_1)) + (fell >= R(PACE_2)) + (fell >= R(PACE_3));
}

static int by_place(const void *a, const void *b) {
	int x = *(const int *)a, y = *(const int *)b;
	return (x > y) - (x < y);
}

// --- What's asleep ---
// Big rooms are mostly things that aren't moving. A row that hasn't changed for a
// while is skipped until it, or a row next to it, changes again. In the other rows only
// the patches near a moving grain are looked at, and those with restless mud or water.
static void find_quiet_rows(int patches) {
	int patch_size = R(PATCH);
	int until = state[S_NOW] + R(REST);
	for (int y = 0; y < H; y++) {
		uint8_t *row = cells + y * W, *old = before + y * W;
		if (memcmp(row, old, (size_t)W) == 0) {
			still[y] = (uint8_t)mini(still[y] + 1, 200);
			continue;
		}
		still[y] = 0;
		int top = maxi(y - 1, 0), bottom = mini(y + 1, H - 1);
		for (int near_y = top; near_y <= bottom; near_y++) loud[near_y] = 1;
		for (int patch = 0; patch < patches; patch++) {
			int x = patch * patch_size;
			if (memcmp(row + x, old + x, (size_t)mini(patch_size, W - x)) == 0) continue;
			for (int near_y = top; near_y <= bottom; near_y++)
				for (int near = maxi(patch - 1, 0); near <= mini(patch + 1, patches - 1); near++) {
					awake[near_y * patches + near] = until;
					awake_busy[near_y * patches + near] = UNSURE;
				}
		}
		memcpy(old, row, (size_t)W);
	}
}

// Could anything in this patch still move by itself, though nothing has for a while?
// Only wet sand with a free side (it slumps or hangs), and water with somewhere to go
// or sand to soak into. The inside of a mud bank or a pool can sleep.
static int restless(int y, int patch) {
	int to = mini((patch + 1) * R(PATCH), W - 1);
	for (int x = maxi(patch * R(PATCH), 1); x < to; x++) {
		int i = y * W + x, mat = cells[i];
		if (mat == WET) {
			if (is_open(i - 1) || is_open(i + 1)) return RESTLESS;
		} else if (mat == WATER) {
			if (at(i - 1) == EMPTY || at(i + 1) == EMPTY || at(i + W) == EMPTY
					|| at(i + W - 1) == EMPTY || at(i + W + 1) == EMPTY || touches_grain(i))
				return RESTLESS;
		} else if (mat == OIL || mat == LAVA) {
			if (at(i - 1) == EMPTY || at(i + 1) == EMPTY || at(i + W) == EMPTY || at(i + W) == WATER
					|| at(i - 1) == FIRE || at(i + 1) == FIRE || at(i - W) == WATER) return RESTLESS;
		} else if (mat == FIRE || mat == STEAM || mat == MELT) {
			return RESTLESS;
		} else if (mat == AETHER) {
			if (is_open(i - W) || is_open(i - W - 1) || is_open(i - W + 1) || at(i - 1) == EMPTY || at(i + 1) == EMPTY) return RESTLESS;
		}
	}
	return ASLEEP;
}

// --- One grain at a time ---
// A grain or drop that hit the ground hard jumps back into the air. world.gd takes it
// from there; it lands again as itself.
static void hop(int i, int fell) {
	int n = state[S_HOPS];
	if (state[S_FLYING] + n > MOST_FLYING || at(i - W) != EMPTY) return;
	float *out = hops + n * HOP_SIZE;
	out[0] = cells[i];
	out[1] = (float)(i % W + 0.5);
	out[2] = (float)(i / W - 0.5);
	out[3] = (float)randf_range(-45.0, 45.0);
	out[4] = (float)-randf_range(25.0, 35.0 + (fell < 120 ? fell : 120) * 0.6);
	state[S_HOPS] = n + 1;
	cells[i] = EMPTY;
}

// Wet sand can stand up straight, but not for ever: a tall wall slowly slides off.
// With water against it, it's mud, and oozes nearly flat.
static void slump(int i) {
	int d = randf() < 0.5 ? 1 : -1;
	int beside = at(i + d);
	if (beside != EMPTY && !thin(beside)) return;
	int ooze = beside == WATER;
	if (randf() > rule[ooze ? OOZE_SLUMP : MUD_SLUMP] || anchor(i) >= 0) return;
	for (int k = 1; k <= R(ooze ? OOZE_CLIFF : MUD_CLIFF); k++)
		if (!is_open(i + d + k * W)) return;
	swap(i, i + d);
}

// Water wanders through wet sand, mostly downward, until it finds a dry grain.
// Returns true if that used up the drop.
static int soak(int i) {
	int spot = i;
	for (int k = 0; k < R(SOAK_DEPTH); k++) {
		double roll = randf();
		int next = spot + (roll < 0.5 ? W : roll < 0.7 ? 1 : roll < 0.9 ? -1 : -W);
		if (at(next) == SAND) {
			cells[next] = WET;
			if (randf() * rule[GRAINS_PER_DROP] < 1.0) {
				cells[i] = EMPTY;
				return 1;
			}
			return 0;
		}
		if (at(next) == WET) spot = next;
	}
	return 0;
}

// Looks both ways along the surface for the nearest lower spot, and returns how
// far water gets toward it this tick. Stays put if it's already level.
static int downhill(int i, int first) {
	int left_open = 1, right_open = 1;
	for (int k = 1; k <= R(WATER_REACH); k++) {
		for (int turn = 0; turn < 2; turn++) {
			int d = turn ? -first : first;
			if (!(d < 0 ? left_open : right_open)) continue;
			int j = i + d * k;
			if (at(j) != EMPTY) {
				if (d < 0) left_open = 0;
				else right_open = 0;
			} else if (at(j + W) == EMPTY) {
				return i + d * mini(k, R(WATER_SPEED));
			}
		}
		if (!left_open && !right_open) break;
	}
	return i;
}

// --- Things that react ---
static int rising, oily, molten;

static double lumps(double x, double y, int seed);

// Lava lights what burns, dries mud, melts sand, and turns to obsidian in water.
// Returns 1 if it isn't lava any more.
static int scorch(int i) {
	const int beside[4] = { i - W, i - 1, i + 1, i + W };
	for (int k = 0; k < 4; k++) {
		int j = beside[k], m = at(j);
		if ((unsigned)j >= (unsigned)N) continue;
		if (m == WATER) {
			cells[j] = STEAM;
			// Not just the skin: a crust thick enough to see and to stand on.
			int thick = 7 + (int)(lumps(i % W / 7.0, 0.5, 5) * 5.0);
			for (int d = 0; d < thick && at(i + d * W) == LAVA; d++) cells[i + d * W] = OBSIDIAN;
			return 1;
		}
		if (is_fuel(m) && randf() < 0.25) cells[j] = FIRE;
		else if (m == WET && randf() < 0.05) cells[j] = SAND;
		else if (m == SAND && randf() < 0.004) cells[j] = GLASS;
		else if (m == EMPTY && k == 0 && randf() < 0.0015) cells[j] = FIRE;
	}
	return 0;
}

// Water makes vines grow: mostly up, and never into a solid lump. Returns 1 if the drop was used.
static int feeds(int i) {
	int root = at(i - 1) == VINE || at(i + 1) == VINE || at(i + W) == VINE || at(i - W) == VINE;
	if (!root || randf() > 0.12) return 0;
	int tip = at(i - W) == VINE ? i - W : at(i + W) == VINE ? i + W : at(i - 1) == VINE ? i - 1 : i + 1;
	// Climb to the end of the stalk, then add a leaf there.
	for (int k = 0; k < 260; k++) {
		int side = (int)(randi() % 3) - 1;
		if (at(tip - W) == VINE) tip -= W;
		else if (at(tip - W + side) == VINE) tip += side - W;
		else break;
	}
	int to = tip - W;
	double roll = randf();
	if (roll < 0.22) to = tip - W + (randf() < 0.5 ? 1 : -1);
	else if (roll < 0.34) to = tip + (randf() < 0.5 ? 1 : -1);
	if ((unsigned)to >= (unsigned)N || !(at(to) == EMPTY || at(to) == WATER)) return 0;
	int took_water = at(to) == WATER;
	cells[to] = VINE;
	if (!took_water && randf() < 0.5) cells[i] = EMPTY;
	return 1;
}

static void burn(int i) {
	const int beside[8] = { i - W, i - 1, i + 1, i + W, i - W - 1, i - W + 1, i + W - 1, i + W + 1 };
	int fuel = 0;
	for (int k = 0; k < 8; k++) {
		int j = beside[k], m = at(j);
		if ((unsigned)j >= (unsigned)N) continue;
		if (m == WATER) {
			cells[i] = STEAM;
			if (randf() < 0.3) cells[j] = STEAM;
			return;
		}
		if (is_fuel(m)) {
			if (fuel != WOOD) fuel = m;
			if (randf() < (m == OIL ? 0.16 : m == VINE ? 0.07 : 0.034)) cells[j] = FIRE;
		} else if (m == WET && randf() < 0.02) cells[j] = SAND;
	}
	if (randf() < (fuel == WOOD ? 0.020 : fuel ? 0.05 : 0.10)) {
		cells[i] = EMPTY;
		// Wood keeps smouldering, downward too, until there's nothing left of it.
		if (fuel == WOOD)
			for (int k = 7; k >= 0; k--)
				if (at(beside[k]) == WOOD && randf() < 0.85) {
					cells[beside[k]] = FIRE;
					break;
				}
		return;
	}
	int up = i - W + (int)(randi() % 3) - 1;
	if (randf() < (fuel ? 0.25 : 0.6) && at(up) == EMPTY) swap(i, up);
}

// Top to bottom, for everything that goes up.
static void rise(void) {
	int patch_size = R(PATCH);
	int patches = (W + patch_size - 1) / patch_size;
	int now = state[S_NOW];
	for (int y = 1; y < H - 1; y++)
		for (int n = 1; n < W - 1; n++) {
			int x = state[S_FLIP] ? n : W - 1 - n;
			int i = y * W + x, mat = cells[i];
			if (mat != AETHER && mat != STEAM && mat != FIRE) continue;
			int spot = y * patches + x / patch_size;
			if (awake[spot] <= now && awake_busy[spot] == ASLEEP) continue;
			if (mat == FIRE) {
				burn(i);
				continue;
			}
			if (mat == STEAM) {
				double fate = randf();
				if (fate < 0.004) cells[i] = WATER;
				else if (fate < 0.022) cells[i] = EMPTY;
				if (cells[i] != STEAM || randf() < 0.45) continue;
			}
			int up = i - W, over = at(up);
			if (over == EMPTY) {
				int far = mat == STEAM ? 1 : pace_after(fall[i]);
				int to = up;
				while (far > 1 && at(to - W) == EMPTY) {
					to -= W;
					far--;
				}
				int fell = fall[i];
				swap(i, to);
				fall[i] = 0;
				fall[to] = (uint8_t)mini(fell + (i - to) / W, 250);
				continue;
			}
			fall[i] = 0;
			if (over == WATER || over == OIL || over == SAND || over == WET) {
				if (randf() < (over == WATER || over == OIL ? 0.4 : 0.05)) swap(i, up);
				continue;
			}
			int d = randf() < 0.5 ? 1 : -1;
			if (at(up + d) == EMPTY) {
				swap(i, up + d);
				continue;
			}
			// Spreads out along the ceiling, toward the nearest higher spot.
			int step = 0, open_l = 1, open_r = 1;
			for (int k = 1; k <= R(WATER_REACH) && !step; k++)
				for (int turn = 0; turn < 2 && !step; turn++) {
					int way = turn ? -d : d;
					if (!(way < 0 ? open_l : open_r)) continue;
					int j = i + way * k;
					if (at(j) != EMPTY) {
						if (way < 0) open_l = 0;
						else open_r = 0;
					} else if (at(j - W) == EMPTY) step = way * mini(k, 6);
				}
			if (step) swap(i, i + step);
		}
}

// Bottom to top, so each grain falls once per tick.
static void step(void) {
	int patch_size = R(PATCH), rest = R(REST);
	int patches = (W + patch_size - 1) / patch_size;
	int flip = state[S_FLIP];
	int soaks = R(SOAK_PER_TICK);
	hanging_count = 0;
	rising = 0;
	oily = 0;
	molten = 0;
	if (!state[S_FRESH]) {
		state[S_NOW] += 1;
		find_quiet_rows(patches);
	}
	int now = state[S_NOW];
	for (int y = H - 2; y > 0; y--) {
		if (still[y] >= rest && still[y - 1] >= rest && still[y + 1] >= rest && !loud[y]) continue;
		loud[y] = 0;
		int n = 0;
		while (n < W - 2) {
			n++;
			int x = flip ? n : W - 1 - n;
			int patch = x / patch_size;
			int spot = y * patches + patch;
			if (awake[spot] <= now) {
				if (awake_busy[spot] == UNSURE) awake_busy[spot] = (uint8_t)restless(y, patch);
				if (awake_busy[spot] == ASLEEP) {
					// Nothing moving around here: on to the next patch.
					n += flip ? (patch + 1) * patch_size - 1 - x : x - patch * patch_size;
					continue;
				}
			}
			loud[y] = 1;
			int i = y * W + x;
			int mat = cells[i];
			if (mat == WOOD && randf() < 0.05) {
				// Crumbs left hanging after a fire glow and go out.
				int held = 0;
				for (int dy = -1; dy <= 1; dy++)
					for (int dx = -1; dx <= 1; dx++)
						if ((dx || dy) && is_hard(i + dy * W + dx)) held++;
				if (held < 3) cells[i] = FIRE;
			}
			if (mat == EMPTY || mat == STONE || mat == GLASS || mat == ROCK || mat == WOOD || mat == VINE || mat == OBSIDIAN) continue;
			if (mat == AETHER || mat == STEAM || mat == FIRE) {
				rising = 1;   // these go up, so rise() looks at them
				continue;
			}
			int down = i + W;
			int below = cells[down];
			int fell = fall[i];
			if (mat == WET) {
				// Holds together, but crumbles at an edge with nothing under it.
				if (below == EMPTY || thin(below)) {
					if (!is_open(i - 1) && !is_open(i + 1)) continue;
					if (at(i - W) == WET || !is_open(i - 1) || !is_open(i + 1)) {
						hanging[hanging_count++] = i;   // part of a clump: slip_ledges decides
						continue;
					}
				} else {
					// The inside of a falling lump hasn't landed until what's under it has.
					if (fell > 0 && (below != WET || fall[down] == 0)) {
						fall[i] = 0;
						if (fell > R(SPLASH_FALL) && randf() < rule[SAND_SPLASH]) {
							hop(i, fell);
							continue;
						}
					}
					slump(i);
					continue;
				}
			} else if (mat == LAVA) {
				molten = 1;
				if (scorch(i)) continue;
				if (randf() > 0.4) continue;   // thick
			} else if (mat == MELT) {
				if (below != EMPTY && !thin(below) && randf() < 0.06) {
					cells[i] = GLASS;
					continue;
				}
			} else if (mat == OIL) {
				oily = 1;
			} else if (mat == WATER && feeds(i)) {
				continue;
			} else if (mat == WATER && soaks > 0 && touches_grain(i) && randf() < 0.2) {
				soaks--;
				if (soak(i)) continue;
			}
			if (below == EMPTY) {
				// What rests on it can follow in this same tick.
				awake[spot - patches] = maxi(awake[spot - patches], now + 1);
				loud[y - 1] = 1;
				// The further it has fallen, the faster it goes.
				int pace = pace_after(fell);
				// Some lag behind or drift, so a falling mass breaks up.
				double stray = pace > 1 ? randf() : 1.0;
				if (stray < 0.18) pace--;
				int to = down;
				while (pace > 1 && at(to + W) == EMPTY) {
					to += W;
					pace--;
				}
				if (stray > 0.93 && stray < 1.0) {
					int aside = stray > 0.965 ? 1 : -1;
					if (at(to + aside) == EMPTY && at(to + aside - W) == EMPTY) to += aside;
				}
				cells[i] = EMPTY;
				cells[to] = (uint8_t)mat;
				fall[i] = 0;
				fall[to] = (uint8_t)mini(fell + (to - i) / W, 250);
				continue;
			}
			if (mat == WATER && below == OIL) {
				if (randf() < 0.5) swap(i, down);   // oil floats
				continue;
			}
			if (thin(below) && below != WATER && mat != WATER && mat != OIL) {
				if (randf() < 0.6) swap(i, down);
				fall[i] = 0;
				continue;
			}
			if (below == WATER && mat != WATER && mat != OIL && mat != LAVA) {
				if (randf() < rule[SINK]) {
					// Sinking sand wobbles from side to side.
					int side = down + (int)(randi() % 3) - 1;
					swap(i, at(side) == WATER ? side : down);
				}
				fall[i] = 0;
				continue;
			}
			if (mat == WET || mat == MELT) continue;
			int d = randf() < 0.5 ? 1 : -1;
			int target = at(down + d);
			if (target == EMPTY || (mat == SAND && target == WATER)) {
				awake[spot - patches] = maxi(awake[spot - patches], now + 1);
				loud[y - 1] = 1;
				swap(i, down + d);
				fall[i] = 0;
				set_fall(down + d, target == WATER ? 0 : mini(fell + 1, 250));
				continue;
			}
			if (fell > 0) {
				// Landed. Hard landings splash, and sand tumbles on along the ground.
				fall[i] = 0;
				if (fell > R(SPLASH_FALL) && at(i - W) == EMPTY
						&& mat != LAVA && randf() < rule[mat == SAND ? SAND_SPLASH : WATER_SPLASH]) {
					hop(i, fell);
					continue;
				}
				if (mat == SAND && at(down - d) != EMPTY) {
					int to = i;
					for (int k = mini(fell / R(TUMBLE), R(TUMBLE_MAX)); k > 0; k--) {
						if (at(to + d) != EMPTY) break;
						to += d;
						if (at(to + W) == EMPTY) break;
					}
					if (to != i) swap(i, to);
					continue;
				}
			}
			if (mat == WATER || mat == OIL || mat == LAVA) {
				int j = downhill(i, d);
				if (j != i) swap(i, j);
			}
		}
	}
}

// --- Pools ---
// Air with more air under it. Air just above a pool doesn't count, so a pipe that
// ends at the surface still pushes its water in.
static int hangs_open(int i) { return at(i) == EMPTY && at(i + W) == EMPTY; }

static int pool_root(int id) {
	while (pool_of[id] != id) {
		pool_of[id] = pool_of[pool_of[id]];
		id = pool_of[id];
	}
	return id;
}

static int pooling = WATER;   // which liquid is being levelled

static int next_water(int from) {
	if (from >= N) return -1;
	uint8_t *found = memchr(cells + from, pooling, (size_t)(N - from));
	return found ? (int)(found - cells) : -1;
}

// Finds each connected body of water and moves its highest surface pixels onto
// its lowest ones, so a pile flattens like a real pool. Waterfalls don't join
// pools together: that water has to fall the normal way.
static void level_pools(void) {
	int strips = 0, top_count = 0;
	int above = 0, above_end = 0;   // the strips in the row above
	int row = 0, row_y = -1;        // the first strip in this row
	int i = next_water(0);
	while (i >= 0) {
		int y = i / W;
		if (y != row_y) {
			above = row;
			above_end = strips;
			if (y != row_y + 1) above = above_end;
			row = strips;
			row_y = y;
		}
		int id = strips++;
		int first = i;
		pool_of[id] = id;
		strip_top[id] = top_count;
		while (at(i) == pooling && i < N) {
			if (at(i - W) == EMPTY) tops[top_count++] = i;
			i++;
		}
		if (i - first <= R(STREAM_WIDTH) && (hangs_open(first - 1) || hangs_open(i))) {
			top_count = strip_top[id];   // a waterfall: touches nothing
			strip_first[id] = 0;
			strip_last[id] = -W;
		} else {
			strip_first[id] = first;
			strip_last[id] = i - 1;
			for (int k = above; k < above_end; k++)
				if (strip_first[k] + W < i && strip_last[k] + W >= first)
					pool_of[pool_root(k)] = pool_root(id);
		}
		strip_tops[id] = top_count - strip_top[id];
		i = next_water(i);
	}
	// Strips were found top to bottom, so each pool's list runs high to low.
	// pool_last: a pool's last strip so far. Its first one starts the chain in 'queue'.
	int pools = 0;
	for (int id = 0; id < strips; id++) pool_last[id] = -1;
	for (int id = 0; id < strips; id++) {
		if (!strip_tops[id]) continue;
		int pool = pool_root(id);
		pool_next[id] = -1;
		if (pool_last[pool] < 0) queue[pools++] = id;
		else pool_next[pool_last[pool]] = id;
		pool_last[pool] = id;
	}
	for (int p = 0; p < pools; p++) {
		int count = 0;
		for (int id = queue[p]; id >= 0; id = pool_next[id]) {
			memcpy(pooled + count, tops + strip_top[id], (size_t)strip_tops[id] * sizeof(int));
			count += strip_tops[id];
		}
		int high = 0, low = count - 1;
		while (high < mini(low, R(LEVEL_RATE)) && pooled[low] / W - pooled[high] / W >= 2)
			swap(pooled[high++], pooled[low--] - W);
	}
}

// --- Clumps of wet sand ---
// Follows wet sand sideways, looking for stone close enough to hang on to.
static int stuck_to_wall(int i) {
	for (int d = -1; d <= 1; d += 2)
		for (int k = 1; k <= R(LEDGE_MAX); k++) {
			int mat = at(i + d * k);
			if (is_hard(i + d * k)) return 1;
			if (mat != WET) break;
		}
	return 0;
}

// Veils stop sand and water, but the player can walk through.
static int in_veil(int x, int y) {
	for (int k = 0; k < veil_count; k++) {
		const int32_t *v = veils + k * 4;
		if (x >= v[0] && y >= v[1] && x < v[0] + v[2] && y < v[1] + v[3]) return 1;
	}
	return 0;
}

static int player_can_sink(void) {
	int px = state[S_X], py = state[S_Y] + 1;
	for (int y = py; y < py + R(PLAYER_H); y++)
		for (int x = px; x < px + R(PLAYER_W); x++)
			if (is_hard(y * W + x) && !in_veil(x, y)) return 0;
	return 1;
}

// A lump of wet sand with nothing holding it falls in one piece, faster and faster,
// and splatters a little where it lands.
static void drop_clump(int count, int seen_mark) {
	int own_mark = new_mark();
	for (int k = 0; k < count; k++) own[clump[k]] = own_mark;
	qsort(clump, (size_t)count, sizeof(int), by_place);
	int fell = 0;
	for (int k = 0; k < count; k++) fell = maxi(fell, fall[clump[k]]);
	int pace = pace_after(fell);
	int moved = 0;
	while (moved < pace) {
		int clear = 1, in_water = 0;
		for (int k = 0; k < count; k++) {
			int mat = at(clump[k] + (moved + 1) * W);
			if (mat == EMPTY) continue;
			int from = clump[k] + W;
			if (from < N && own[from] == own_mark) continue;
			if (!thin(mat)) {
				clear = 0;
				break;
			}
			in_water = 1;
		}
		if (!clear) break;
		if (in_water && randf() > rule[SINK]) {
			fell = 0;
			break;
		}
		// Lowest first, so whatever is under it swaps up through the lump.
		for (int k = count - 1; k >= 0; k--) swap(clump[k] + moved * W, clump[k] + (moved + 1) * W);
		moved++;
		if (in_water) {
			fell = 0;
			break;
		}
	}
	for (int k = 0; k < count; k++) fall[clump[k]] = 0;
	for (int k = 0; k < count; k++) {
		int i = clump[k] + moved * W;
		if (i >= N) continue;
		fall[i] = (uint8_t)(moved > 0 ? mini(fell + moved, 250) : 0);
		seen[i] = seen_mark;
	}
}

// Looks at each wet clump as a whole. Grains too far from a wall drop off, and
// a clump that only clings to one wall slides. Bridges and plugs stay put.
static void slip_ledges(void) {
	int ticks = ++state[S_TICKS];
	int most = R(CLUMP_MAX), ledge = R(LEDGE_MAX), pw = R(PLAYER_W), ph = R(PLAYER_H);
	memset(anchored, 0xff, (size_t)N * sizeof(int32_t));
	int edge_mark = new_mark(), seen_mark = new_mark();
	for (int k = 0; k < hanging_count; k++) edges[hanging[k]] = edge_mark;
	for (int h = 0; h < hanging_count; h++) {
		int start = hanging[h];
		if (cells[start] != WET || seen[start] == seen_mark) continue;
		int count = 1, n = 0, wall_count = 0;
		int on_left = 0, on_right = 0, held = 0, stood = 0;
		clump[0] = start;
		seen[start] = seen_mark;
		while (n < count && count < most) {
			int i = clump[n++];
			int y = i / W, x = i % W;
			for (int d = -1; d <= 1; d += 2) {
				if (!is_hard(i + d)) continue;
				if (d < 0) on_left = 1;
				else on_right = 1;
				int known = 0;
				for (int k = 0; k < wall_count && !known; k++) known = walls[k] == x + d;
				if (!known) walls[wall_count++] = x + d;
			}
			held = held || is_hard(i + W) || at(i + W) == SAND;
			stood = stood || (y == state[S_Y] + ph && x >= state[S_X] && x < state[S_X] + pw);
			const int beside[4] = { i - 1, i + 1, i - W, i + W };
			for (int k = 0; k < 4; k++) {
				int next = beside[k];
				if (at(next) == WET && seen[next] != seen_mark) {
					seen[next] = seen_mark;
					clump[count++] = next;
				}
			}
		}
		int huge = count >= most;
		if (!huge && wall_count == 0 && !held && count > 1) {
			drop_clump(count, seen_mark);
			if (stood && player_can_sink()) state[S_Y] += 1;
			continue;
		}
		int slips = !huge && !held && on_left != on_right
				&& ticks % R(stood ? SLIP_TICKS_STOOD : SLIP_TICKS) == 0;

		// Lowest grains first, so the clump keeps its shape.
		qsort(clump, (size_t)count, sizeof(int), by_place);
		for (int k = count - 1; k >= 0; k--) {
			int i = clump[k];
			int x = i % W, wall = -1000;
			for (int j = 0; j < wall_count; j++)
				if (abs(x - walls[j]) < abs(x - wall)) wall = walls[j];
			int in_reach = abs(x - wall) <= ledge;
			if (edges[i] == edge_mark && !in_reach && !(huge && stuck_to_wall(i))) {
				swap(i, i + W);
				continue;
			}
			if (slips) {
				swap(i, i + W);
				i += W;
			}
			if (in_reach && i < N) anchored[i] = wall;
		}
		if (slips && stood && player_can_sink()) state[S_Y] += 1;
	}
}

// --- Landing ---
// The closest empty cell, searching through sand and water but never stone.
static int nearest_gap(int start) {
	if (at(start) == EMPTY) return start;
	int count = 1, seen_mark = new_mark();
	if ((unsigned)start >= (unsigned)N) return -1;
	queue[0] = start;
	seen[start] = seen_mark;
	for (int n = 0; n < count && n < 1500; n++) {
		int i = queue[n];
		if (cells[i] == EMPTY) return i;
		const int beside[4] = { i - W, i - 1, i + 1, i + W };
		for (int k = 0; k < 4; k++) {
			int next = beside[k];
			if (!is_hard(next) && seen[next] != seen_mark) {
				seen[next] = seen_mark;
				queue[count++] = next;
			}
		}
	}
	return -1;
}

// How far out from a wall a wet grain would hang here, or -1 if it would fall.
static int wall_distance(int i) {
	const int beside[4] = { i - 1, i + 1, i - W, i + W };
	for (int k = 0; k < 4; k++) {
		int next = beside[k];
		if (is_hard(next) && k < 2) return 1;
		if (anchor(next) >= 0 && at(next) == WET) {
			int out = abs(i % W - anchor(next));
			if (out <= R(LEDGE_MAX)) return out;
		}
	}
	return -1;
}

// Is there solid ground under here? Grains that are still falling don't count.
static int on_solid(int i) {
	int below = i + W;
	while (at(below) == WET) {
		if (anchor(below) >= 0) return 0;
		below += W;
	}
	return !is_open(below);
}

// Wet sand squishes through the clump to a gap where it will hold. It fills whole
// rows out from the wall, so ledges come out flat enough to stand on.
static int splat(int start) {
	if ((unsigned)start >= (unsigned)N) return start;
	if (at(start) == EMPTY && on_solid(start)) return start;
	int count = 1, found = 0, best = start, best_score = INT32_MAX, seen_mark = new_mark();
	queue[0] = start;
	seen[start] = seen_mark;
	for (int n = 0; n < count && n < R(SPLAT_SEARCH) && found < R(SPLAT_CHOICES); n++) {
		int i = queue[n];
		if (cells[i] == EMPTY) {
			int out = wall_distance(i);
			if (out >= 0 || on_solid(i)) {
				int score = abs(i / W - start / W) * R(LEDGE_MAX) + maxi(out, 0);
				found++;
				if (score < best_score) {
					best_score = score;
					best = i;
				}
			}
		}
		const int beside[4] = { i - 1, i + 1, i - W, i + W };
		for (int k = 0; k < 4; k++) {
			int next = beside[k];
			if ((at(next) == EMPTY || at(next) == WET) && seen[next] != seen_mark) {
				seen[next] = seen_mark;
				queue[count++] = next;
			}
		}
	}
	return best;
}

// --- Talking to Godot ---
#define BYTES GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY
#define INTS GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY
#define FLOATS GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY
#define DOUBLES GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY
#define INT GDEXTENSION_VARIANT_TYPE_INT
#define MOST_ARGS 11

typedef struct {
	const char *name;
	void (*call)(const GDExtensionConstTypePtr *args, int64_t *result);
	int returns, count;
	GDExtensionVariantType types[MOST_ARGS];
	const char *names[MOST_ARGS];
} Method;

static int fail(const char *what) {
	print_error(what, "SandCore", "sand.c", 0, 1);
	return 0;
}

static int64_t length(GDExtensionVariantType type, GDExtensionConstTypePtr array) {
	int64_t n = 0;
	size_of[type]((GDExtensionTypePtr)array, NULL, &n, 0);
	return n;
}

// Checks an array is as long as it must be before anything reads or writes it.
static void *data(GDExtensionVariantType type, GDExtensionConstTypePtr array, int64_t need) {
	int64_t n = length(type, array);
	if (n < need || n == 0) return NULL;
	GDExtensionTypePtr a = (GDExtensionTypePtr)array;
	return type == BYTES ? (void *)byte_at(a, 0) : type == INTS ? (void *)int_at(a, 0)
		: type == FLOATS ? (void *)float_at(a, 0) : (void *)double_at(a, 0);
}

static void call_rules(const GDExtensionConstTypePtr *args, int64_t *result) {
	(void)result;
	if (length(DOUBLES, args[0]) != RULE_COUNT) {
		fail("RULES in world.gd doesn't match the list in sand.c.");
		return;
	}
	memcpy(rule, data(DOUBLES, args[0], RULE_COUNT), sizeof rule);
	if (R(PATCH) < 1 || R(TUMBLE) < 1 || R(SLIP_TICKS) < 1 || R(SLIP_TICKS_STOOD) < 1) {
		rule[PATCH] = 0;
		fail("PATCH, TUMBLE and the SLIP_TICKS have to be at least 1.");
	}
}

static void call_tick(const GDExtensionConstTypePtr *args, int64_t *result) {
	(void)result;
	if (!(state = data(INTS, args[9], STATE_COUNT)) || R(PATCH) < 1) {
		fail("tick() needs rules() first, and a full state.");
		return;
	}
	W = state[S_W];
	H = state[S_H];
	N = W * H;
	if (W < 3 || H < 3 || W > 16384 || H > 16384) {
		fail("That's not a room size.");
		return;
	}
	int patches = (W + R(PATCH) - 1) / R(PATCH);
	cells = data(BYTES, args[0], N);
	before = data(BYTES, args[1], N);
	still = data(BYTES, args[2], H);
	awake = data(INTS, args[3], (int64_t)H * patches);
	awake_busy = data(BYTES, args[4], (int64_t)H * patches);
	loud = data(BYTES, args[5], H);
	fall = data(BYTES, args[6], N);
	anchored = data(INTS, args[7], N);
	hops = data(FLOATS, args[8], (MOST_FLYING + 1) * HOP_SIZE);
	veil_count = (int)(length(INTS, args[10]) / 4);
	veils = veil_count ? data(INTS, args[10], 0) : NULL;
	if (!cells || !before || !still || !awake || !awake_busy || !loud || !fall || !anchored || !hops) {
		fail("One of the arrays is too short for this room.");
		return;
	}
	if (!make_room(N)) {
		fail("Out of memory.");
		return;
	}
	state[S_HOPS] = 0;
	step();
	if (rising) rise();
	pooling = WATER;
	level_pools();
	if (oily) {
		pooling = OIL;
		level_pools();
	}
	if (molten && state[S_NOW] % 3 == 0) {
		pooling = LAVA;
		level_pools();
	}
	slip_ledges();
}

// Sets up for one search. Returns false if something is off.
static int look_in(GDExtensionConstTypePtr all_cells, GDExtensionConstTypePtr width) {
	int64_t n = length(BYTES, all_cells), w = *(const int64_t *)width;
	if (w < 3 || n < w || n > INT32_MAX / 8 || !(cells = data(BYTES, all_cells, n))) return fail("That's not a room.");
	W = (int)w;
	N = (int)n;
	return make_room(N) || fail("Out of memory.");
}

static void call_nearest_gap(const GDExtensionConstTypePtr *args, int64_t *result) {
	*result = look_in(args[0], args[1]) ? nearest_gap((int)*(const int64_t *)args[2]) : -1;
}

static void call_splat(const GDExtensionConstTypePtr *args, int64_t *result) {
	*result = *(const int64_t *)args[3];
	if (!look_in(args[0], args[2])) return;
	if (!(anchored = data(INTS, args[1], N))) {
		fail("splat() needs an anchor for every cell.");
		return;
	}
	*result = splat((int)*result);
}

// --- Light ---
// Light spreads out from everything that glows, through the air and a little way into
// stone, one square of 2 x 2 pixels at a time. It bends round corners and fades.
#define LIGHT_MOST 40000
static float glow[LIGHT_MOST * 3], pass[LIGHT_MOST];

static void spread(int gw, int gh, int back) {
	const int dx[4] = { -1, 0, -1, 1 }, dy[4] = { 0, -1, -1, -1 };
	for (int n = 0; n < gw * gh; n++) {
		int c = back ? gw * gh - 1 - n : n;
		int x = c % gw, y = c / gw;
		float t = pass[c], slant = t * t * 0.985f / (t > 0.9f ? 0.955f : t);
		for (int k = 0; k < 4; k++) {
			int nx = x + (back ? -dx[k] : dx[k]), ny = y + (back ? -dy[k] : dy[k]);
			if (nx < 0 || ny < 0 || nx >= gw || ny >= gh) continue;
			float *from = glow + (ny * gw + nx) * 3, *to = glow + c * 3;
			float keep = k < 2 ? t : slant;
			for (int m = 0; m < 3; m++) {
				float v = from[m] * keep;
				if (v > to[m]) to[m] = v;
			}
		}
	}
}

// How much light gets through a square, in one step, on its way from a lamp. Unlike glow,
// this light goes straight and leaves shadows.
static float clear[LIGHT_MOST], lit_by[LIGHT_MOST], ray[LIGHT_MOST * 3];

static float smooth(float lo, float hi, float v) {
	v = (v - lo) / (hi - lo);
	v = v < 0 ? 0 : v > 1 ? 1 : v;
	return v * v * (3 - 2 * v);
}

// Things that move and stand in the light: x, y, radius, how solid (0 to 1).
static void block(int gw, int gh, int64_t left, int64_t top, const float *b) {
	float x = (b[0] - left) * 0.5f, y = (b[1] - top) * 0.5f, r = b[2] * 0.5f;
	if (!(x > -50 && y > -50 && x < gw + 50 && y < gh + 50 && r < 40)) return;
	int x0 = (int)(x - r - 1), x1 = (int)(x + r + 1), y0 = (int)(y - r - 1), y1 = (int)(y + r + 1);
	for (int j = y0 < 0 ? 0 : y0; j <= y1 && j < gh; j++)
		for (int i = x0 < 0 ? 0 : x0; i <= x1 && i < gw; i++) {
			float dx = i + 0.5f - x, dy = j + 0.5f - y, far = r + 0.35f;
			if (dx * dx + dy * dy <= far * far) clear[j * gw + i] *= 1.0f - b[3];
		}
}

// One lamp: x, y, red, green, blue, reach, which way it points (0, 0 = everywhere), how
// narrow (0 = half of everything, near 1 = a thin beam). Each square asks the two squares
// between it and the lamp how much light got that far, so shadows get softer with distance.
static void cast(int gw, int gh, int64_t left, int64_t top, const float *b) {
	float lx = (b[0] - left) * 0.5f, ly = (b[1] - top) * 0.5f, reach = b[5] * 0.5f;
	if (!(reach > 1 && reach < 400 && lx > -400 && ly > -400 && lx < 800 && ly < 800)) return;
	int cx = (int)floorf(lx), cy = (int)floorf(ly);
	if (cx < 0 || cy < 0 || cx >= gw || cy >= gh) return;
	int aimed = b[6] != 0 || b[7] != 0;
	int R = (int)reach + 1;
	for (int qy = -1; qy <= 1; qy += 2)
		for (int qx = -1; qx <= 1; qx += 2)
			for (int j = 0; j <= R; j++) {
				int y = cy + j * qy;
				if (y < 0 || y >= gh) break;
				for (int i = 0; i <= R; i++) {
					int x = cx + i * qx;
					if (x < 0 || x >= gw) break;
					int c = y * gw + x;
					float v = 1.0f;
					if (i || j) {
						if (i >= j) {
							float s = (float)j / i;
							v = lit_by[c - qx] * (1 - s) + (j ? lit_by[c - qx - qy * gw] : 0) * s;
						} else {
							float s = (float)i / j;
							v = lit_by[c - qy * gw] * (1 - s) + (i ? lit_by[c - qx - qy * gw] : 0) * s;
						}
						if (i > 2 || j > 2) v *= clear[c];
					}
					lit_by[c] = v;
					// The squares straight above, below and beside belong to two quarters.
					if (v < 0.004f || (i == 0 && qx > 0) || (j == 0 && qy > 0)) continue;
					float dx = x + 0.5f - lx, dy = y + 0.5f - ly, far = sqrtf(dx * dx + dy * dy);
					if (far >= reach) continue;
					float way = 1 - far / reach, power = v * way * way * (0.55f + 5.0f / (far + 5.0f));
					if (aimed) power *= smooth(b[8], b[8] + (1 - b[8]) * 0.55f, (dx * b[6] + dy * b[7]) / (far + 0.01f));
					for (int m = 0; m < 3; m++) ray[c * 3 + m] += b[2 + m] * power;
				}
			}
}

// The moon: red, green, blue, and how far it slants for every step down.
static void moonlight(const uint8_t *c, int64_t w, int64_t h, int gw, int gh, int64_t left, int64_t top, const float *b) {
	float slant = b[3];
	for (int y = 0; y < gh; y++)
		for (int x = 0; x < gw; x++) {
			int g = y * gw + x;
			float v = 1.0f, from = x - slant;
			if (y && from >= 0 && from < gw - 1) {
				int i = (int)from;
				v = lit_by[g - x - gw + i] * (1 - from + i) + lit_by[g - x - gw + i + 1] * (from - i);
			} else {   // off the picture: look up along the light for a roof
				float px = left + x * 2, py = top + y * 2;
				while (py > 0 && v > 0) {
					py -= 4;
					px -= slant * 4;
					int64_t ix = (int64_t)px, iy = (int64_t)py;
					if (ix < 5 || ix >= w - 5 || iy < 5) break;   // the edge of the room isn't a roof
					if (iy < h && (c[iy * w + ix] == STONE || c[iy * w + ix] == ROCK || c[iy * w + ix] == SAND)) v = 0;
				}
			}
			int64_t wx = left + x * 2, wy = top + y * 2;
			if (wy >= 5 && wx >= 5 && wx < w - 5) v *= clear[g];
			lit_by[g] = v;
			for (int m = 0; m < 3; m++) ray[g * 3 + m] += b[m] * v;
		}
}

// light(cells, width, left, top, across, down, lamps, beams, blocks, moon, picture): lamps are x, y, red, green, blue.
static void call_light(const GDExtensionConstTypePtr *args, int64_t *result) {
	int64_t w = *(const int64_t *)args[1], left = *(const int64_t *)args[2], top = *(const int64_t *)args[3];
	int64_t gw = *(const int64_t *)args[4], gh = *(const int64_t *)args[5], n = length(BYTES, args[0]);
	*result = 0;
	if (w < 3 || n < w || gw < 2 || gh < 2 || gw * gh > LIGHT_MOST) {
		fail("light() got sizes that don't work.");
		return;
	}
	const uint8_t *c = data(BYTES, args[0], n);
	uint8_t *out = data(BYTES, args[10], gw * gh * 3);
	int64_t lamps = length(FLOATS, args[6]) / 5;
	const float *lamp = lamps ? data(FLOATS, args[6], 0) : NULL;
	if (!c || !out) return;
	int64_t h = n / w;
	static const float shine[KINDS][3] = { [FIRE] = { 1.5f, 0.75f, 0.28f }, [LAVA] = { 1.45f, 0.50f, 0.14f },
		[AETHER] = { 0.50f, 0.62f, 1.25f }, [MELT] = { 1.4f, 0.8f, 0.35f }, [VINE] = { 0.03f, 0.10f, 0.07f } };
	for (int64_t y = 0; y < gh; y++)
		for (int64_t x = 0; x < gw; x++) {
			int64_t wx = left + x * 2, wy = top + y * 2, g = y * gw + x;
			glow[g * 3] = glow[g * 3 + 1] = glow[g * 3 + 2] = 0.0f;
			float through = 0.0f;
			for (int k = 0; k < 4; k++) {
				int64_t px = wx + (k & 1), py = wy + (k >> 1);
				int m = px < 0 || py < 0 || px >= w || py >= h ? STONE : c[py * w + px];
				through += m == EMPTY || (m >= OIL && m != OBSIDIAN) ? 0.957f : m == WATER || m == GLASS ? 0.935f : 0.76f;
				if (m < KINDS)
					for (int j = 0; j < 3; j++)
						if (shine[m][j] > glow[g * 3 + j]) glow[g * 3 + j] = shine[m][j];
			}
			pass[g] = through * 0.25f;
			float open = 0.0f;
			for (int k = 0; k < 4; k++) {
				int64_t px = wx + (k & 1), py = wy + (k >> 1);
				int m = px < 0 || py < 0 || px >= w || py >= h ? STONE : c[py * w + px];
				open += m == EMPTY || (m >= FIRE && m != VINE && m != OBSIDIAN) ? 1.0f : m == GLASS ? 0.985f : m == WATER ? 0.975f : m == VINE || m == OIL ? 0.90f : m == SAND || m == WET ? 0.74f : 0.62f;
			}
			clear[g] = open * 0.25f;
			ray[g * 3] = ray[g * 3 + 1] = ray[g * 3 + 2] = 0.0f;
		}
	for (int64_t k = 0; k < lamps; k++, lamp += 5) {
		int64_t x = ((int64_t)lamp[0] - left) / 2, y = ((int64_t)lamp[1] - top) / 2;
		if (x < 0 || y < 0 || x >= gw || y >= gh) continue;
		for (int j = 0; j < 3; j++)
			if (lamp[2 + j] > glow[(y * gw + x) * 3 + j]) glow[(y * gw + x) * 3 + j] = lamp[2 + j];
	}
	for (int turn = 0; turn < 2; turn++) {
		spread((int)gw, (int)gh, 0);
		spread((int)gw, (int)gh, 1);
	}
	int64_t beams = length(FLOATS, args[7]) / 9, blocks = length(FLOATS, args[8]) / 4;
	const float *beam = beams ? data(FLOATS, args[7], 0) : NULL, *thing = blocks ? data(FLOATS, args[8], 0) : NULL;
	for (int64_t k = 0; k < blocks; k++) block((int)gw, (int)gh, left, top, thing + k * 4);
	if (length(FLOATS, args[9]) >= 4) moonlight(c, w, h, (int)gw, (int)gh, left, top, data(FLOATS, args[9], 4));
	for (int64_t k = 0; k < beams && k < 40; k++) cast((int)gw, (int)gh, left, top, beam + k * 9);
	for (int64_t k = 0; k < gw * gh * 3; k++) {
		float v = (glow[k] + ray[k]) * 127.5f;
		out[k] = (uint8_t)(v > 255.0f ? 255.0f : v);
	}
	*result = 1;
}

// --- Natural shapes ---
static uint32_t scramble(int x, int y, int seed) {
	uint32_t v = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + (uint32_t)seed * 2246822519u;
	v = (v ^ (v >> 13)) * 1274126177u;
	return v ^ (v >> 16);
}

static double lumps(double x, double y, int seed) {
	int ix = (int)(x < 0 ? x - 1 : x), iy = (int)(y < 0 ? y - 1 : y);
	double fx = x - ix, fy = y - iy;
	fx = fx * fx * (3 - 2 * fx);
	fy = fy * fy * (3 - 2 * fy);
	double a = scramble(ix, iy, seed) / 4294967295.0, b = scramble(ix + 1, iy, seed) / 4294967295.0;
	double c = scramble(ix, iy + 1, seed) / 4294967295.0, d = scramble(ix + 1, iy + 1, seed) / 4294967295.0;
	return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy;
}

// roughen(cells, width, numbers): turns one thing into another wherever the noise is high.
// numbers: x, y, w, h, from (-1 = anything but stone), to, lump width, lump height, how much (0-1), seed, softer edges
static void call_roughen(const GDExtensionConstTypePtr *args, int64_t *result) {
	int64_t n = length(BYTES, args[0]), w = *(const int64_t *)args[1];
	const double *v = length(DOUBLES, args[2]) >= 11 ? data(DOUBLES, args[2], 11) : NULL;
	*result = 0;
	if (!v || w < 3 || n < w) {
		fail("roughen() needs 11 numbers.");
		return;
	}
	uint8_t *c = data(BYTES, args[0], n);
	int h = (int)(n / w), x0 = maxi((int)v[0], 0), y0 = maxi((int)v[1], 0);
	int x1 = mini((int)(v[0] + v[2]), (int)w), y1 = mini((int)(v[1] + v[3]), h);
	for (int y = y0; y < y1; y++)
		for (int x = x0; x < x1; x++) {
			uint8_t *cell = &c[y * w + x];
			if (v[4] < 0 ? *cell == STONE : *cell != (int)v[4]) continue;
			double high = lumps(x / v[6], y / v[7], (int)v[9]) * 0.6 + lumps(x / v[6] * 2.3 + 9, y / v[7] * 2.3, (int)v[9] + 1) * 0.28
				+ lumps(x / 2.6, y / 2.6, (int)v[9] + 2) * 0.12;
			if (v[10] > 0) {
				// Less of it near the sides of the box, so it ends in a natural edge.
				double edge = mini(mini(x - x0, x1 - 1 - x), mini(y - y0, y1 - 1 - y)) / v[10];
				if (edge < 1) high *= 0.45 + 0.55 * edge;
			}
			if (high > 1.0 - v[8]) {
				*cell = (uint8_t)v[5];
				(*result)++;
			}
		}
}

// shape(cells, width, numbers): fills one shape with natural, uneven edges.
// numbers: kind (0 = round, 1 = box, 2 = a thick line), x, y, a, b (half sizes, or the line's
// other end), thickness of the line, what to fill with, what to replace (-1 = anything),
// how uneven, how big the bumps are, seed
static void call_shape(const GDExtensionConstTypePtr *args, int64_t *result) {
	int64_t n = length(BYTES, args[0]), w = *(const int64_t *)args[1];
	const double *v = length(DOUBLES, args[2]) >= 11 ? data(DOUBLES, args[2], 11) : NULL;
	*result = 0;
	if (!v || w < 3 || n < w) {
		fail("shape() needs 11 numbers.");
		return;
	}
	uint8_t *c = data(BYTES, args[0], n);
	int h = (int)(n / w), kind = (int)v[0], seed = (int)v[10];
	double cx = v[1], cy = v[2], a = v[3], b = v[4], thick = v[5], rough = v[8], big = v[9] < 1 ? 1 : v[9];
	double pad = rough + 2;
	double lx = kind == 2 ? (cx < a ? cx : a) - thick : cx - a, rx = kind == 2 ? (cx > a ? cx : a) + thick : cx + a;
	double ty = kind == 2 ? (cy < b ? cy : b) - thick : cy - b, by = kind == 2 ? (cy > b ? cy : b) + thick : cy + b;
	for (int y = maxi((int)(ty - pad), 0); y < mini((int)(by + pad) + 1, h); y++)
		for (int x = maxi((int)(lx - pad), 0); x < mini((int)(rx + pad) + 1, (int)w); x++) {
			double dx = x + 0.5 - cx, dy = y + 0.5 - cy, out;
			if (kind == 0) {
				double ex = dx / a, ey = dy / b, far = ex * ex + ey * ey;
				// Close enough to the real distance from the edge.
				out = (far - 1) * 0.5 * (a < b ? a : b);
			} else if (kind == 1) {
				double ox = (dx < 0 ? -dx : dx) - a, oy = (dy < 0 ? -dy : dy) - b;
				out = ox > oy ? ox : oy;
			} else {
				double gx = a - cx, gy = b - cy, len = gx * gx + gy * gy;
				double t = len > 0 ? (dx * gx + dy * gy) / len : 0;
				t = t < 0 ? 0 : t > 1 ? 1 : t;
				double ex = dx - gx * t, ey = dy - gy * t, far = ex * ex + ey * ey;
				out = (far - thick * thick) / (2 * thick);
			}
			if (rough > 0) out += (lumps(x / big + 500, y / big + 500, seed) * 0.7 + lumps(x / big * 2.7 + 500, y / big * 2.7 + 500, seed + 7) * 0.3 - 0.5) * 2 * rough;
			uint8_t *cell = &c[(int64_t)y * w + x];
			if (out < 0 && (v[7] < 0 || *cell == (int)v[7])) {
				*cell = (uint8_t)v[6];
				(*result)++;
			}
		}
}

static const Method methods[] = {
	{ "rules", call_rules, 0, 1, { DOUBLES }, { "numbers" } },
	{ "tick", call_tick, 0, 11,
		{ BYTES, BYTES, BYTES, INTS, BYTES, BYTES, BYTES, INTS, FLOATS, INTS, INTS },
		{ "cells", "before", "still", "awake", "busy", "loud", "fall", "anchored", "hops", "state", "veils" } },
	{ "nearest_gap", call_nearest_gap, 1, 3, { BYTES, INT, INT }, { "cells", "width", "start" } },
	{ "splat", call_splat, 1, 4, { BYTES, INTS, INT, INT }, { "cells", "anchored", "width", "start" } },
	{ "light", call_light, 1, 11, { BYTES, INT, INT, INT, INT, INT, FLOATS, FLOATS, FLOATS, FLOATS, BYTES },
		{ "cells", "width", "left", "top", "across", "down", "lamps", "beams", "blocks", "moon", "picture" } },
	{ "shape", call_shape, 1, 3, { BYTES, INT, DOUBLES }, { "cells", "width", "numbers" } },
	{ "roughen", call_roughen, 1, 3, { BYTES, INT, DOUBLES }, { "cells", "width", "numbers" } },
};
#define METHODS ((int)(sizeof methods / sizeof *methods))

static void from_typed(void *method, GDExtensionClassInstancePtr self, const GDExtensionConstTypePtr *args, GDExtensionTypePtr result) {
	(void)self;
	int64_t r = 0;
	((const Method *)method)->call(args, &r);
	if (((const Method *)method)->returns) *(int64_t *)result = r;
}

static void from_variants(void *method, GDExtensionClassInstancePtr self, const GDExtensionConstVariantPtr *args,
		GDExtensionInt count, GDExtensionVariantPtr result, GDExtensionCallError *error) {
	(void)self;
	const Method *m = method;
	GDExtensionConstTypePtr typed[MOST_ARGS];
	variant_nil(result);
	if (count != m->count) {
		error->error = count < m->count ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
		error->expected = m->count;
		return;
	}
	for (int k = 0; k < m->count; k++) {
		if (variant_type(args[k]) != m->types[k]) {
			error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
			error->argument = k;
			error->expected = m->types[k];
			return;
		}
		// The array itself, not a copy, so what's written here shows up in world.gd.
		typed[k] = inside[m->types[k]]((GDExtensionVariantPtr)args[k]);
	}
	int64_t r = 0;
	m->call(typed, &r);
	error->error = GDEXTENSION_CALL_OK;
	if (m->returns) variant_from_int(result, &r);
}

static GDExtensionInterfaceGetProcAddress get;
static GDExtensionClassLibraryPtr library;
typedef struct { uint64_t space[2]; } Name;   // big enough for a StringName or a String

static void free_nothing(void *data, GDExtensionClassInstancePtr self) { (void)data; (void)self; }

static void start(void *data, GDExtensionInitializationLevel level) {
	(void)data;
	if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
	GDExtensionInterfaceStringNameNewWithLatin1Chars name_of = (void *)get("string_name_new_with_latin1_chars");
	GDExtensionInterfaceStringNewWithLatin1Chars text_of = (void *)get("string_new_with_latin1_chars");
	GDExtensionInterfaceClassdbRegisterExtensionClass4 add_class = (void *)get("classdb_register_extension_class4");
	GDExtensionInterfaceClassdbRegisterExtensionClassMethod add_method = (void *)get("classdb_register_extension_class_method");
	static Name class_name, parent, nothing, method_name[METHODS], arg_name[METHODS][MOST_ARGS];
	static Name no_text;
	name_of(&class_name, "SandCore", 1);
	name_of(&parent, "Object", 1);
	name_of(&nothing, "", 1);
	text_of(&no_text, "");
	GDExtensionClassCreationInfo4 info = { .is_abstract = 1, .is_exposed = 1, .free_instance_func = free_nothing };
	add_class(library, &class_name, &parent, &info);
	for (int m = 0; m < METHODS; m++) {
		GDExtensionPropertyInfo args[MOST_ARGS];
		GDExtensionClassMethodArgumentMetadata plain[MOST_ARGS] = { 0 };
		for (int k = 0; k < methods[m].count; k++) {
			name_of(&arg_name[m][k], methods[m].names[k], 1);
			args[k] = (GDExtensionPropertyInfo){ methods[m].types[k], &arg_name[m][k], &nothing, 0, &no_text, 6 };
		}
		GDExtensionPropertyInfo returns = { INT, &nothing, &nothing, 0, &no_text, 6 };
		name_of(&method_name[m], methods[m].name, 1);
		GDExtensionClassMethodInfo method = {
			.name = &method_name[m], .method_userdata = (void *)&methods[m],
			.call_func = from_variants, .ptrcall_func = from_typed,
			.method_flags = GDEXTENSION_METHOD_FLAG_NORMAL | GDEXTENSION_METHOD_FLAG_STATIC,
			.has_return_value = (GDExtensionBool)methods[m].returns, .return_value_info = &returns,
			.argument_count = (uint32_t)methods[m].count, .arguments_info = args, .arguments_metadata = plain,
		};
		add_method(library, &class_name, &method);
	}
}

static void stop(void *data, GDExtensionInitializationLevel level) {
	(void)data;
	if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
	Name class_name;
	((GDExtensionInterfaceStringNameNewWithLatin1Chars)(void *)get("string_name_new_with_latin1_chars"))(&class_name, "SandCore", 1);
	((GDExtensionInterfaceClassdbUnregisterExtensionClass)(void *)get("classdb_unregister_extension_class"))(library, &class_name);
}

#ifdef _WIN32
__declspec(dllexport)
#else
__attribute__((visibility("default")))
#endif
GDExtensionBool sand_init(GDExtensionInterfaceGetProcAddress get_address, GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
	get = get_address;
	library = lib;
	byte_at = (void *)get("packed_byte_array_operator_index");
	int_at = (void *)get("packed_int32_array_operator_index");
	float_at = (void *)get("packed_float32_array_operator_index");
	double_at = (void *)get("packed_float64_array_operator_index");
	print_error = (void *)get("print_error");
	variant_type = (void *)get("variant_get_type");
	variant_nil = (void *)get("variant_new_nil");
	variant_from_int = ((GDExtensionInterfaceGetVariantFromTypeConstructor)(void *)get("get_variant_from_type_constructor"))(INT);
	GDExtensionInterfaceStringNameNewWithLatin1Chars name_of = (void *)get("string_name_new_with_latin1_chars");
	GDExtensionInterfaceVariantGetPtrUtilityFunction utility = (void *)get("variant_get_ptr_utility_function");
	GDExtensionInterfaceVariantGetPtrBuiltinMethod builtin = (void *)get("variant_get_ptr_builtin_method");
	GDExtensionInterfaceGetVariantGetInternalPtrFunc inner = (void *)get("variant_get_ptr_internal_getter");
	static Name names[4];
	name_of(&names[0], "randf", 1);
	name_of(&names[1], "randi", 1);
	name_of(&names[2], "randf_range", 1);
	name_of(&names[3], "size", 1);
	gd_randf = utility(&names[0], HASH_RANDF);
	gd_randi = utility(&names[1], HASH_RANDI);
	gd_randf_range = utility(&names[2], HASH_RANDF_RANGE);
	const GDExtensionVariantType used[] = { BYTES, INTS, FLOATS, DOUBLES, INT };
	for (int k = 0; k < 5; k++) {
		inside[used[k]] = inner(used[k]);
		if (used[k] != INT && !(size_of[used[k]] = builtin(used[k], &names[3], HASH_SIZE))) return 0;
	}
	if (!gd_randf || !gd_randi || !gd_randf_range) return 0;
	init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	init->initialize = start;
	init->deinitialize = stop;
	return 1;
}
