--!strict
-- Unlockable titles (shown over your head), aquarium decorations (shown in your tank once owned) and
-- hook skins (the lure in the dive). Unlocked by milestones and achievements; equipped in Rewards.

return {
	titles = {
		{ id = "Collector", text = "Collector", color = "#5BD15B" },
		{ id = "OceanLegend", text = "Ocean Legend", color = "#FFB020" },
		{ id = "SecretKeeper", text = "Secret Keeper", color = "#E6E6FA" },
		{ id = "ShinyHunter", text = "Shiny Hunter", color = "#FFE45C" },
		{ id = "Completionist", text = "Completionist", color = "#FF5CF0" },
		{ id = "Tycoon", text = "Aquarium Tycoon", color = "#7CFF4F" },
		{ id = "MasterAngler", text = "Master Angler", color = "#2F9BFF" },
		{ id = "LegendHunter", text = "Legend Hunter", color = "#FFB020" },
		{ id = "MythSeeker", text = "Myth Seeker", color = "#FF3D6E" },
		{ id = "ShinyMaster", text = "Shiny Master", color = "#FFE45C" },
		{ id = "Aquascaper", text = "Aquascaper", color = "#26C6B0" },
		{ id = "OceanExplorer", text = "Ocean Explorer", color = "#4FC3F7" },
		{ id = "DeepDiver", text = "Deep Diver", color = "#8A4FFF" },
		{ id = "MythMaster", text = "Myth Master", color = "#76FF03" },
		{ id = "VoidDiver", text = "Void Diver", color = "#B388FF" },
		{ id = "DeepExplorer", text = "Deep Explorer", color = "#E040FB" },
	},
	-- plan: Visual/Decorations builder; region: the ocean region whose completion unlocks it
	decorations = {
		{ id = "TreasureChest", name = "Treasure Chest", plan = "chest" },
		{ id = "CoralArch", name = "Coral Arch", plan = "arch", color = "#FF7F7F", region = "CoralCove" },
		{ id = "KelpTower", name = "Kelp Tower", plan = "kelp", color = "#2E8B57", region = "KelpwoodForest" },
		{
			id = "SapphireCrystal",
			name = "Sapphire Crystal",
			plan = "crystal",
			color = "#2F6BFF",
			region = "SapphireReef",
		},
		{ id = "ShipAnchor", name = "Ship Anchor", plan = "anchor", color = "#5A5A5A", region = "SunkenShipwreck" },
		{ id = "TwilightLamp", name = "Twilight Lamp", plan = "lamp", color = "#B05CFF", region = "TwilightWaters" },
		{ id = "TrenchVent", name = "Trench Vent", plan = "vent", color = "#3A3A4A", region = "MidnightTrench" },
		{
			id = "KingdomThrone",
			name = "Kingdom Throne",
			plan = "throne",
			color = "#B71C1C",
			region = "AbyssalKingdom",
		},
		{ id = "AncientRuins", name = "Ancient Ruins", plan = "ruins", color = "#CFC6B0", region = "ForgottenDeep" },
	},
	hooks = {
		{ id = "Default", name = "Classic Lure", color = "#FF4545" },
		{ id = "GoldenHook", name = "Golden Hook", color = "#FFD23F" },
	},
}
