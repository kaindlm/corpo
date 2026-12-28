extends RefCounted
## Glows and steam for each income level, placed to match the lights in that block.

## Where, how big and what color.
const HALOS := {
	"high":
	[
		[Vector3(31, 2, 31), Vector2(34, 20), Color(0.05, 0.036, 0.02)],
		[Vector3(31, 1, 31), Vector2(12, 8), Color(0.012, 0.06, 0.062)],
		[Vector3(15, 18.5, 15), Vector2(30, 14), Color(0.05, 0.034, 0.018)],
		[Vector3(15, 35, 15), Vector2(26, 14), Color(0.035, 0.025, 0.014)],
		[Vector3(12, 18, 29), Vector2(14, 10), Color(0.008, 0.042, 0.045)],
		[Vector3(30, 14, 17), Vector2(20, 12), Color(0.01, 0.034, 0.03)],
		[Vector3(17, 3, 39), Vector2(26, 11), Color(0.055, 0.036, 0.018)],
		[Vector3(39, 3, 15), Vector2(26, 11), Color(0.055, 0.036, 0.018)],
	],
	"high_middle":
	[
		[Vector3(31, 2.5, 31), Vector2(34, 20), Color(0.06, 0.042, 0.022)],
		[Vector3(38.5, 10.8, 20.4), Vector2(10, 16), Color(0.014, 0.03, 0.045)],
		[Vector3(26.2, 10.8, 22), Vector2(13, 9), Color(0.05, 0.016, 0.004)],
		[Vector3(22.8, 9.5, 27.8), Vector2(13, 9), Color(0.005, 0.03, 0.026)],
		[Vector3(20.2, 14.5, 39), Vector2(12, 20), Color(0.045, 0.008, 0.02)],
		[Vector3(17, 25, 33), Vector2(22, 12), Color(0.045, 0.03, 0.015)],
		[Vector3(17, 3, 39), Vector2(26, 11), Color(0.05, 0.034, 0.017)],
		[Vector3(39, 3, 15), Vector2(26, 11), Color(0.05, 0.034, 0.017)],
	],
	"middle":
	[
		[Vector3(31, 3, 22), Vector2(30, 13), Color(0.05, 0.05, 0.042)],
		[Vector3(22.8, 8.6, 31), Vector2(14, 10), Color(0.005, 0.035, 0.03)],
		[Vector3(22.9, 17, 37), Vector2(12, 24), Color(0.055, 0.034, 0.004)],
		[Vector3(15, 14.5, 39), Vector2(12, 22), Color(0.04, 0.012, 0.002)],
		[Vector3(15.5, 32.6, 15.5), Vector2(18, 12), Color(0.022, 0.01, 0.055)],
		[Vector3(36.4, 2.5, 37), Vector2(10, 7), Color(0.04, 0.042, 0.036)],
		[Vector3(40.8, 6.6, 27), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(40.8, 6.6, 10), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(9.5, 6.6, 40.8), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(25.5, 6.6, 40.8), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
	],
	"low_middle":
	[
		[Vector3(15.9, 34.4, 15), Vector2(22, 15), Color(0.07, 0.042, 0.004)],
		[Vector3(22.7, 13.5, 28), Vector2(14, 28), Color(0.075, 0.012, 0.03)],
		[Vector3(11.3, 13.6, 39), Vector2(14, 26), Color(0.004, 0.03, 0.01)],
		[Vector3(21.2, 17, 13), Vector2(12, 22), Color(0.006, 0.014, 0.055)],
		[Vector3(38.7, 9.4, 21.8), Vector2(12, 17), Color(0.075, 0.01, 0.018)],
		[Vector3(30.5, 3, 34), Vector2(24, 12), Color(0.075, 0.045, 0.02)],
		[Vector3(38, 8.2, 37.6), Vector2(10, 8), Color(0.018, 0.016, 0.015)],
		[Vector3(22.9, 13.6, 37.6), Vector2(10, 20), Color(0.05, 0.022, 0.004)],
		[Vector3(40.8, 6.6, 27), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(40.8, 6.6, 10), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(9.5, 6.6, 40.8), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(25.5, 6.6, 40.8), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
	],
	"low":
	[
		[Vector3(16.5, 33, 15), Vector2(26, 18), Color(0.012, 0.075, 0.058)],
		[Vector3(24.5, 14, 30), Vector2(20, 34), Color(0.085, 0.018, 0.012)],
		[Vector3(13.5, 14, 41), Vector2(18, 32), Color(0.05, 0.016, 0.036)],
		[Vector3(31, 3, 31), Vector2(34, 20), Color(0.075, 0.042, 0.018)],
		[Vector3(23, 9, 24.4), Vector2(9, 12), Color(0.01, 0.05, 0.08)],
		[Vector3(37.6, 10.4, 22), Vector2(9, 14), Color(0.01, 0.05, 0.08)],
		[Vector3(40.8, 6.6, 27), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(40.8, 6.6, 10), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(9.5, 6.6, 40.8), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(25.5, 6.6, 40.8), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
	],
	"slums":
	[
		[Vector3(28, 19.5, 11.2), Vector2(30, 20), Color(0.075, 0.068, 0.055)],
		[Vector3(22.9, 10.8, 33.6), Vector2(14, 24), Color(0.008, 0.018, 0.07)],
		[Vector3(10.6, 9.6, 39.6), Vector2(13, 22), Color(0.004, 0.035, 0.012)],
		[Vector3(27.4, 1.6, 34.2), Vector2(10, 8), Color(0.16, 0.06, 0.014)],
		[Vector3(34.4, 1.6, 29.4), Vector2(10, 8), Color(0.16, 0.06, 0.014)],
		[Vector3(29.6, 1.6, 26.4), Vector2(10, 8), Color(0.16, 0.06, 0.014)],
		[Vector3(22.4, 17.8, 23.8), Vector2(10, 18), Color(0.05, 0.02, 0.003)],
		[Vector3(31, 3, 31), Vector2(34, 20), Color(0.06, 0.032, 0.012)],
		[Vector3(15, 10, 22), Vector2(18, 24), Color(0.03, 0.018, 0.008)],
	],
}
## Where, how big, what color and how thick.
const STEAM := {
	"high": [],
	"high_middle":
	[
		[Vector3(29.4, 3.6, 38.4), Vector2(4, 6), Color(0.3, 0.26, 0.2), 0.4],
		[Vector3(36, 5, 47.5), Vector2(9, 10), Color(0.14, 0.13, 0.12), 0.35],
	],
	"middle":
	[
		[Vector3(36, 5, 47.5), Vector2(10, 12), Color(0.18, 0.17, 0.15), 0.5],
		[Vector3(9, 4.5, 46), Vector2(9, 10), Color(0.18, 0.16, 0.14), 0.45],
		[Vector3(33, 18, 13), Vector2(7, 9), Color(0.13, 0.13, 0.12), 0.4],
		[Vector3(13, 25, 29), Vector2(7, 9), Color(0.13, 0.13, 0.12), 0.4],
	],
	"low_middle":
	[
		[Vector3(26.4, 4.4, 33), Vector2(5, 8), Color(0.34, 0.25, 0.16), 0.55],
		[Vector3(30.4, 4.4, 33), Vector2(5, 8), Color(0.34, 0.25, 0.16), 0.55],
		[Vector3(34.4, 4.4, 33), Vector2(5, 8), Color(0.34, 0.25, 0.16), 0.55],
		[Vector3(36, 5, 47.5), Vector2(10, 12), Color(0.2, 0.17, 0.14), 0.55],
		[Vector3(47, 4, 33), Vector2(8, 9), Color(0.2, 0.16, 0.12), 0.5],
		[Vector3(17, 26, 29), Vector2(8, 11), Color(0.13, 0.13, 0.12), 0.5],
	],
	"low":
	[
		[Vector3(9, 4.5, 46), Vector2(9, 10), Color(0.22, 0.17, 0.13), 0.55],
		[Vector3(36, 5, 47.5), Vector2(10, 12), Color(0.19, 0.17, 0.15), 0.55],
		[Vector3(47, 4, 33), Vector2(8, 9), Color(0.2, 0.16, 0.12), 0.5],
		[Vector3(26, 5, 29), Vector2(6, 8), Color(0.36, 0.17, 0.10), 0.5],
		[Vector3(33, 4.5, 34), Vector2(5, 7), Color(0.34, 0.23, 0.13), 0.45],
		[Vector3(17, 31, 29), Vector2(8, 11), Color(0.13, 0.13, 0.12), 0.5],
		[Vector3(32, 22, 14), Vector2(8, 11), Color(0.12, 0.13, 0.13), 0.5],
		[Vector3(22.9, 6, 23), Vector2(6, 11), Color(0.10, 0.17, 0.19), 0.5],
	],
	"slums":
	[
		[Vector3(27.4, 5.2, 34.2), Vector2(6, 11), Color(0.24, 0.16, 0.11), 0.7],
		[Vector3(34.4, 5.2, 29.4), Vector2(6, 11), Color(0.24, 0.16, 0.11), 0.7],
		[Vector3(29.6, 5.2, 26.4), Vector2(6, 11), Color(0.24, 0.16, 0.11), 0.7],
		[Vector3(36.4, 4.4, 38), Vector2(5, 7), Color(0.32, 0.22, 0.14), 0.5],
		[Vector3(13, 20, 31), Vector2(9, 13), Color(0.12, 0.11, 0.1), 0.6],
		[Vector3(31, 12, 14), Vector2(9, 13), Color(0.14, 0.12, 0.1), 0.6],
		[Vector3(17, 30, 14), Vector2(10, 14), Color(0.1, 0.1, 0.1), 0.5],
		[Vector3(36, 5, 47.5), Vector2(10, 12), Color(0.18, 0.15, 0.12), 0.55],
	],
}
