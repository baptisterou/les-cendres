class_name Perles
extends RefCounted
## Écrit par tools/perles.py, ne pas modifier à la main.

const LIEUX: Array[Vector2] = [
	Vector2(1.05, 1.36), Vector2(1.98, 1.75), Vector2(2.92, 1.75), Vector2(5.62, 2.65), Vector2(7.09, 3.34), Vector2(8.56, 3.29),
	Vector2(10.84, 3.07), Vector2(11.57, 3.81), Vector2(13.52, 6.14), Vector2(14.39, 8.97), Vector2(14.74, 9.85), Vector2(14.59, 12.72),
	Vector2(13.84, 13.79), Vector2(11.08, 15.52), Vector2(10.09, 16.50), Vector2(9.10, 16.74), Vector2(8.10, 16.24), Vector2(6.00, 15.90),
	Vector2(4.70, 16.54), Vector2(3.39, 16.69), Vector2(1.29, 17.38), Vector2(0.72, 18.28), Vector2(0.47, 19.80), Vector2(0.84, 21.85),
	Vector2(0.84, 24.09), Vector2(1.60, 25.05), Vector2(3.04, 25.17), Vector2(5.55, 25.21), Vector2(7.21, 25.67), Vector2(8.70, 25.57),
	Vector2(10.29, 25.19), Vector2(11.42, 26.40), Vector2(12.56, 27.01), Vector2(13.44, 28.75), Vector2(13.24, 29.66), Vector2(14.31, 29.95),
	Vector2(15.24, 29.37), Vector2(17.09, 29.27), Vector2(17.77, 29.91), Vector2(17.93, 31.97), Vector2(17.39, 33.08), Vector2(16.27, 33.43),
	Vector2(14.09, 33.52), Vector2(12.75, 33.95), Vector2(11.41, 33.89), Vector2(8.66, 33.58), Vector2(7.08, 33.72), Vector2(5.70, 33.51),
	Vector2(3.05, 33.68), Vector2(2.17, 34.16), Vector2(0.12, 35.83), Vector2(-0.96, 36.78), Vector2(-2.05, 37.11), Vector2(-1.35, 37.76),
	Vector2(0.14, 38.21), Vector2(1.64, 38.16), Vector2(3.51, 39.90), Vector2(3.76, 41.06), Vector2(5.48, 42.21), Vector2(6.46, 43.15),
	Vector2(7.32, 43.57), Vector2(8.18, 44.05), Vector2(8.26, 45.95), Vector2(6.02, 48.39), Vector2(4.55, 49.13), Vector2(2.96, 48.94),
	Vector2(1.28, 48.60), Vector2(-1.84, 49.93), Vector2(-3.93, 50.84), Vector2(-5.08, 51.60), Vector2(-4.24, 52.72), Vector2(-4.39, 53.77),
	Vector2(-4.64, 55.37), Vector2(-3.56, 55.78), Vector2(-4.47, 57.69), Vector2(-5.52, 58.65), Vector2(-6.47, 58.86), Vector2(-3.71, 60.18),
	Vector2(-3.65, 61.36), Vector2(-4.13, 62.69), Vector2(-4.44, 64.26), Vector2(-3.87, 65.06), Vector2(-2.31, 67.00), Vector2(-1.88, 67.83),
	Vector2(0.27, 69.81), Vector2(1.44, 70.70), Vector2(2.70, 70.83), Vector2(3.86, 70.18), Vector2(6.44, 70.16), Vector2(7.53, 70.97),
	Vector2(8.62, 71.28), Vector2(9.71, 71.10), Vector2(12.34, 71.34), Vector2(13.67, 71.81), Vector2(15.42, 72.01), Vector2(16.13, 74.19),
	Vector2(16.22, 75.45), Vector2(14.95, 77.24), Vector2(13.62, 78.09), Vector2(12.41, 78.23), Vector2(10.41, 78.57), Vector2(9.46, 79.17),
	Vector2(8.51, 79.46), Vector2(6.84, 81.52), Vector2(6.13, 82.61), Vector2(4.64, 82.06), Vector2(2.93, 81.58), Vector2(1.87, 82.47),
	Vector2(-0.68, 83.07), Vector2(-1.65, 83.89), Vector2(-2.63, 83.96), Vector2(-2.46, 84.98), Vector2(-1.13, 85.77), Vector2(0.21, 85.82),
	Vector2(2.59, 86.69), Vector2(3.68, 87.64), Vector2(4.65, 87.97), Vector2(5.74, 87.76), Vector2(7.53, 88.40), Vector2(8.54, 89.22),
	Vector2(9.45, 89.44), Vector2(11.31, 89.74), Vector2(12.16, 90.54), Vector2(14.06, 91.75), Vector2(14.59, 94.16), Vector2(13.65, 94.95),
	Vector2(12.59, 94.36), Vector2(9.84, 96.33), Vector2(6.31, 97.15), Vector2(5.15, 97.67), Vector2(4.16, 97.87), Vector2(1.92, 99.31),
	Vector2(0.90, 100.16), Vector2(-0.74, 99.44), Vector2(-1.08, 100.61), Vector2(-0.95, 102.48), Vector2(-0.06, 103.50), Vector2(0.92, 103.77),
	Vector2(1.81, 103.25), Vector2(3.18, 102.45), Vector2(4.11, 104.94), Vector2(4.25, 105.97), Vector2(4.67, 106.84), Vector2(5.65, 111.05),
	Vector2(6.45, 112.82), Vector2(7.30, 113.36), Vector2(8.10, 112.62), Vector2(8.14, 115.77), Vector2(8.79, 116.44), Vector2(7.65, 119.65),
	Vector2(5.90, 120.83), Vector2(4.22, 120.44), Vector2(2.47, 118.45), Vector2(-7.40, 2.40), Vector2(-7.40, 3.80), Vector2(4.70, 18.20),
	Vector2(3.95, 19.50), Vector2(2.45, 19.50), Vector2(1.70, 18.20), Vector2(2.45, 16.90), Vector2(1.80, 49.25),
]
