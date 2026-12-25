class_name Perles
extends RefCounted
## Écrit par tools/perles.py, ne pas modifier à la main.

const LIEUX: Array[Vector2] = [
	Vector2(1.00, 1.21), Vector2(2.01, 1.59), Vector2(5.50, 2.22), Vector2(6.90, 2.77), Vector2(8.31, 2.82), Vector2(10.65, 3.38),
	Vector2(11.40, 4.19), Vector2(13.52, 6.14), Vector2(14.39, 8.97), Vector2(14.74, 9.85), Vector2(14.59, 12.72), Vector2(13.84, 13.79),
	Vector2(11.10, 15.46), Vector2(10.08, 16.43), Vector2(9.07, 16.66), Vector2(8.06, 16.15), Vector2(5.93, 15.89), Vector2(4.62, 16.54),
	Vector2(3.32, 16.68), Vector2(1.14, 17.42), Vector2(0.57, 18.33), Vector2(0.48, 19.85), Vector2(0.84, 21.86), Vector2(0.84, 24.09),
	Vector2(1.60, 25.04), Vector2(3.04, 25.17), Vector2(5.57, 25.21), Vector2(7.23, 25.67), Vector2(8.72, 25.57), Vector2(11.22, 26.67),
	Vector2(12.04, 27.72), Vector2(13.53, 28.96), Vector2(14.30, 29.94), Vector2(15.32, 29.34), Vector2(17.19, 29.35), Vector2(17.92, 30.06),
	Vector2(17.71, 32.35), Vector2(16.90, 33.37), Vector2(16.09, 33.78), Vector2(13.43, 33.34), Vector2(12.36, 33.64), Vector2(11.43, 33.58),
	Vector2(8.74, 33.98), Vector2(7.30, 34.20), Vector2(5.86, 33.82), Vector2(2.88, 33.76), Vector2(1.79, 34.31), Vector2(0.53, 35.65),
	Vector2(1.52, 37.88), Vector2(2.17, 38.84), Vector2(3.97, 41.47), Vector2(4.35, 42.47), Vector2(6.52, 42.21), Vector2(7.39, 43.07),
	Vector2(8.17, 44.09), Vector2(8.75, 44.88), Vector2(8.57, 45.82), Vector2(6.87, 47.92), Vector2(5.78, 48.85), Vector2(4.69, 49.04),
	Vector2(3.59, 48.49), Vector2(1.43, 49.63), Vector2(-0.68, 49.54), Vector2(-1.88, 49.94), Vector2(-4.09, 50.88), Vector2(-4.90, 51.71),
	Vector2(-5.84, 52.11), Vector2(-4.89, 54.23), Vector2(-5.78, 55.32), Vector2(-4.50, 55.40), Vector2(-3.36, 55.88), Vector2(-4.48, 57.69),
	Vector2(-5.52, 58.65), Vector2(-6.47, 58.86), Vector2(-3.70, 60.04), Vector2(-3.63, 61.27), Vector2(-4.25, 63.34), Vector2(-4.93, 64.22),
	Vector2(-6.38, 64.46), Vector2(-4.97, 65.47), Vector2(-3.97, 65.71), Vector2(-2.21, 67.58), Vector2(-1.68, 68.72), Vector2(0.70, 70.55),
	Vector2(1.89, 71.46), Vector2(3.08, 71.48), Vector2(4.27, 70.63), Vector2(6.77, 70.26), Vector2(7.85, 71.21), Vector2(8.94, 71.55),
	Vector2(10.02, 71.28), Vector2(12.35, 71.35), Vector2(13.60, 71.90), Vector2(15.31, 72.00), Vector2(15.87, 74.41), Vector2(15.78, 75.58),
	Vector2(14.54, 77.32), Vector2(13.46, 78.28), Vector2(12.49, 78.61), Vector2(11.41, 78.40), Vector2(9.30, 79.19), Vector2(8.29, 79.95),
	Vector2(7.28, 80.11), Vector2(5.59, 79.94), Vector2(2.96, 81.47), Vector2(1.84, 82.32), Vector2(0.84, 82.14), Vector2(-0.55, 81.87),
	Vector2(-1.26, 85.04), Vector2(-0.32, 86.00), Vector2(0.63, 86.35), Vector2(1.58, 86.09), Vector2(3.62, 87.00), Vector2(4.51, 88.09),
	Vector2(5.40, 88.44), Vector2(6.30, 88.05), Vector2(8.16, 88.95), Vector2(9.05, 89.97), Vector2(9.95, 90.25), Vector2(10.84, 89.80),
	Vector2(12.38, 89.99), Vector2(14.07, 93.07), Vector2(13.26, 94.16), Vector2(12.45, 94.63), Vector2(11.60, 95.13), Vector2(9.72, 96.35),
	Vector2(8.27, 96.97), Vector2(6.82, 96.99), Vector2(5.56, 97.65), Vector2(4.61, 98.35), Vector2(3.26, 99.33), Vector2(3.66, 100.19),
	Vector2(3.64, 101.62), Vector2(3.36, 102.88), Vector2(3.68, 103.77), Vector2(4.35, 106.65), Vector2(4.62, 107.85), Vector2(5.20, 108.71),
	Vector2(5.20, 109.79), Vector2(4.96, 110.83), Vector2(6.39, 112.09), Vector2(8.06, 112.21), Vector2(8.75, 113.09), Vector2(8.06, 113.85),
	Vector2(8.09, 115.78), Vector2(8.70, 116.45), Vector2(7.65, 119.64), Vector2(5.90, 120.81), Vector2(4.22, 120.42), Vector2(2.47, 118.43),
	Vector2(-7.40, 2.40), Vector2(-7.40, 3.80), Vector2(4.70, 18.20), Vector2(3.95, 19.50), Vector2(2.45, 19.50), Vector2(1.70, 18.20),
	Vector2(2.45, 16.90), Vector2(1.00, 49.00), Vector2(2.60, 49.35), Vector2(3.40, 49.25),
]
