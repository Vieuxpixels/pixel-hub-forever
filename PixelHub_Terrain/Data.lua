-- Les tables que les dossiers de chaque continent viennent remplir.
local _, ns = ...
PixelHubTerrainData = PixelHubTerrainData or {}
PixelHubTerrainRoads = { RoadCells = {}, RoadEdges = {}, RoadNodeCoverage = {} }
ns.RoadCells, ns.RoadNodeCoverage = PixelHubTerrainRoads.RoadCells, PixelHubTerrainRoads.RoadNodeCoverage

-- Les tracés de routes sont compressés : chaque carré est décompressé au moment où le moteur le lit, sans être gardé.
ns.RoadEdges = setmetatable({}, { __index = function(maps, map)
	local packed = PixelHubTerrainRoads.RoadEdges[map]
	if not packed then return end
	local open = setmetatable({}, { __index = function(_, k)
		local raw = packed[k] and C_EncodingUtil.DecodeBase64(packed[k])
		return raw and C_EncodingUtil.DecompressString(raw, Enum.CompressionMethod.Zlib)
	end })
	rawset(maps, map, open)
	return open
end })
