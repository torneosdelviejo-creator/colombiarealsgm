HalloweenHW = HalloweenHW or {}

HalloweenHW.SKIN_FANTASMA = 55
HalloweenHW.SKIN_GHOSTFACE = 56
HalloweenHW.SKIN_CIVIL = 7
HalloweenHW.NEED_FANTASMA = 30
HalloweenHW.NEED_GHOSTFACE = 60
HalloweenHW.NEED_PICO = 60
HalloweenHW.MAX_CALABAZAS = 60
HalloweenHW.END_Y, HalloweenHW.END_M, HalloweenHW.END_D = 2026, 11, 4
HalloweenHW.END_H, HalloweenHW.END_MIN = 23, 59

-- Puntos de getpos (duplicados se descartan al armar).
local RAW = {
	{ 1392.588, -1629.651, 13.547, 274.45 },
	{ 1409.201, -1498.668, 13.561, 327.57 },
	{ 1414.892, -1323.356, 9.192, 217.89 },
	{ 1426.846, -1356.730, 13.579, 194.99 },
	{ 1133.015, -1109.324, 24.611, 170.16 },
	{ 932.646, -922.401, 42.602, 211.72 },
	{ 1448.908, -915.988, 37.788, 349.71 },
	{ 1419.556, -964.616, 37.480, 166.43 },
	{ 1835.193, -1023.121, 24.667, 171.89 },
	{ 1896.437, -1075.595, 23.938, 138.54 },
	{ 1935.572, -1060.498, 24.412, 27.50 },
	{ 2351.098, -1245.079, 22.500, 273.57 },
	{ 2391.477, -1204.367, 27.476, 33.76 },
	{ 2622.315, -1198.473, 62.276, 241.10 },
	{ 2767.021, -1193.158, 69.410, 0.18 },
	{ 2803.560, -1205.108, 25.454, 117.44 },
	{ 2776.393, -1582.335, 16.641, 295.44 },
	{ 2787.036, -1950.279, 13.547, 141.10 },
	{ 2764.778, -2086.347, 12.969, 172.89 },
	{ 2764.327, -2238.050, 5.052, 266.67 },
	{ 2344.229, -2155.908, 13.547, 182.11 },
	{ 2062.229, -2155.771, 13.633, 49.73 },
	{ 1926.946, -2128.771, 13.578, 39.35 },
	{ 1684.004, -2007.997, 14.129, 253.69 },
	{ 2251.852, -2160.895, 6.673, 70.62 },
	{ 2112.636, -1496.542, 10.422, 164.51 },
	{ 2684.787, -1552.984, 23.177, 74.28 },
	{ 2785.768, -1415.219, 16.250, 227.06 },
	{ 2045.198, -2031.952, 13.547, 326.55 },
	{ 2067.608, -1970.687, 13.547, 135.15 },
	{ 1958.653, -1578.010, 13.586, 352.52 },
	{ 1954.805, -1549.803, 13.648, 11.97 },
	{ 1908.486, -1577.639, 19.417, 59.63 },
	{ 2134.980, -1786.384, 13.519, 155.17 },
	{ 2140.980, -1801.772, 16.147, 243.53 },
	{ 2154.743, -1709.198, 15.086, 355.00 },
	{ 2178.324, -1602.207, 14.346, 56.33 },
	{ 2058.996, -1553.611, 13.462, 237.61 },
	{ 2019.947, -1786.398, 13.547, 38.98 },
	{ 1270.672, -1662.613, 19.734, 224.28 },
	{ 1163.043, -1634.298, 13.999, 237.16 },
	{ 962.302, -1728.118, 13.547, 323.07 },
	{ 987.437, -1705.479, 14.930, 62.49 },
	{ 855.573, -1630.591, 13.555, 168.55 },
	{ 832.900, -1852.991, 8.393, 182.60 },
	{ 678.769, -1681.892, 3.102, 299.54 },
	{ 678.757, -1616.328, 3.420, 245.48 },
	{ 707.630, -1472.849, 5.469, 130.80 },
	{ 829.039, -1455.454, 13.632, 307.12 },
	{ 947.149, -1352.347, 13.344, 229.16 },
	{ 995.413, -1249.299, 15.031, 158.29 },
	{ 951.956, -1056.174, 28.745, 132.80 },
	{ 811.056, -1098.304, 25.906, 270.07 },
	{ 696.323, -1201.458, 15.125, 301.71 },
	{ 778.228, -1120.222, 23.828, 150.33 },
	{ 808.874, -1160.278, 16.977, 246.66 },
	{ 927.944, -1195.381, 16.977, 26.33 },
	{ 929.380, -1299.161, 13.716, 68.27 },
	{ 666.160, -1380.553, 21.842, 30.74 },
	{ 481.530, -1334.962, 15.448, 86.74 },
	{ 406.468, -1310.087, 14.915, 44.07 },
	{ 278.193, -1387.475, 14.103, 329.27 },
	{ 136.777, -1505.378, 18.766, 31.05 },
	{ 225.581, -1422.333, 51.609, 12.25 },
	{ 436.962, -1263.211, 45.419, 171.59 },
	{ 1577.531, -1470.240, 14.239, 144.52 },
	{ 1723.593, -1563.324, 14.148, 48.65 },
	{ 1813.539, -1435.969, 13.594, 59.25 },
	{ 1862.796, -1449.927, 13.485, 284.26 },
	{ 2021.236, -1363.556, 23.984, 315.53 },
	{ 2023.749, -1271.433, 20.983, 236.46 },
	{ 1972.832, -1304.150, 20.830, 244.73 },
	{ 1917.328, -1324.459, 14.188, 62.39 },
	{ 1813.597, -1282.804, 13.622, 219.08 },
	{ 1766.916, -1264.186, 14.130, 245.84 },
}

HalloweenHW.POS = {}
do
	local seen = {}
	for i = 1, #RAW do
		local p = RAW[i]
		local k = string.format("%.1f:%.1f", p[1], p[2])
		if not seen[k] then
			seen[k] = true
			HalloweenHW.POS[#HalloweenHW.POS + 1] = { x = p[1], y = p[2], z = p[3], rz = p[4] }
		end
	end
	HalloweenHW.MAX_CALABAZAS = #HalloweenHW.POS
	HalloweenHW.NEED_PICO = #HalloweenHW.POS
	if HalloweenHW.NEED_GHOSTFACE >= HalloweenHW.NEED_PICO then
		HalloweenHW.NEED_GHOSTFACE = math.max(1, HalloweenHW.NEED_PICO - 1)
	end
	if HalloweenHW.NEED_FANTASMA >= HalloweenHW.NEED_GHOSTFACE then
		HalloweenHW.NEED_FANTASMA = math.max(1, HalloweenHW.NEED_GHOSTFACE - 1)
	end
end

function HalloweenHW.secondsLeft()
	local n = getRealTime()
	if type(os) == "table" and type(os.time) == "function" then
		local now = os.time()
		local fin = os.time({
			year = HalloweenHW.END_Y,
			month = HalloweenHW.END_M,
			day = HalloweenHW.END_D,
			hour = HalloweenHW.END_H,
			min = HalloweenHW.END_MIN,
			sec = 59,
		})
		if type(now) == "number" and type(fin) == "number" then
			return math.max(0, fin - now)
		end
	end
	local ny = (n.year or 0) + 1900
	local nm = (n.month or 0) + 1
	local nd, nh, nmin, ns = n.monthday or 1, n.hour or 0, n.minute or 0, n.second or 0
	local function pack(y, m, d, h, mi, s)
		return ((((y * 12 + m) * 32 + d) * 24 + h) * 60 + mi) * 60 + s
	end
	return math.max(0, pack(HalloweenHW.END_Y, HalloweenHW.END_M, HalloweenHW.END_D, HalloweenHW.END_H, HalloweenHW.END_MIN, 59) - pack(ny, nm, nd, nh, nmin, ns))
end

function HalloweenHW.eventActive()
	return HalloweenHW.secondsLeft() > 0
end

function HalloweenHW.formatCountdown(sec)
	sec = math.max(0, tonumber(sec) or 0)
	if sec <= 0 then
		return "EVENTO TERMINADO"
	end
	local d = math.floor(sec / 86400)
	local h = math.floor((sec % 86400) / 3600)
	local m = math.floor((sec % 3600) / 60)
	local s = sec % 60
	if d > 0 then
		return string.format("%02dD  %02dH  %02dM  %02dS", d, h, m, s)
	end
	return string.format("%02dH  %02dM  %02dS", h, m, s)
end
