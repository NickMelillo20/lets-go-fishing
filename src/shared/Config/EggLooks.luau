--!strict
-- The egg of every animal: { color 1 (shell), color 2, ..., "words" }. Visual/Blocks/EggKit draws the words
-- (markings, eyes, ears, horns, wings ...). "word:3" uses color 3, a color that ends in ! glows.

-- stylua: ignore
local EggLooks: { [string]: { string } } = {
	-- Coral Cove
	Clownfish = { "#FF7A1A", "#FFFFFF", "#22232B", "bands edges:3 eyes smile dorsal:3 sidefins:3 tail:3" },
	Piggyfin = { "#FFB3C6", "#FF7FA2", "#FF6F91", "eyes snout side tail feet" },
	Pufferfish = { "#F2C94C", "#FFF9E3", "#8A6A2A", "half eyes lips:3 quills:3 sidefins:3" },
	Cluckfish = { "#FFFFFF", "#EF3340", "#FFB52E", "eyes beak wattle comb:2 wings:3 feet:3" },
	Lionfish = { "#D9442B", "#FFF0E0", "rings eyes smile crest fins sidefins tail" },
	MooShark = { "#FFFFFF", "#22232B", "#FFA9C0", "#F1E3BC", "patches eyes snout:3 horns:4 dorsal" },
	GoldenMantaRay = { "#FFC83D", "#FFF2B0", "#C98A17", "belly eyes smile horns:3 sidefins:3 tail:3 dots:2" },
	SeaUnicorn = { "#FFFFFF", "#FFC1E6", "#FF80DF", "#7FE3FF", "base:4 eyes snout horn:3 hair:3 cat:2" },
	-- Kelpwood Forest
	Garibaldi = { "#FF6A00", "#FFB070", "#C04A00", "eyes lips spikes:3 sidefins:3 tail:2 dots:2" },
	Moofish = { "#FFFFFF", "#22232B", "#FFA9C0", "#F1E3BC", "patches eyes snout:3 side:2 horns:4 feet:2" },
	MorayEel = { "#4F8A34", "#C9D96A", "#24480F", "belly spots:3 eyes teeth spikes:3" },
	LeafySeaDragon = { "#9ADE32", "#E4FFB0", "#4FA53A", "belly eyes snout:3 crest:2 fins:2 sidefins:3" },
	Baaracuda = { "#F7F7F2", "#4A4D63", "#D5DAF0", "dots:3 face:2 wide:1 side:2 tuft:1 fangs feet" },
	GiantOctopus = { "#D6453C", "#FFC2C4", "#8E1F1A", "spots eyes smile tentacles" },
	Kelpie = { "#2E8B3D", "#A7E8B4", "#1C5A2A", "#FFD94F", "dots:4 eyes snout hair:3 cat:2 feet:4" },
	SpiritStag = { "#DDFDF5", "#8DF0EA!", "#FFD94F", "dots eyes muzzle:1 side:2 antlers gem:3 feet:3" },
	-- Sunken reef
	Parrotfish = { "#2EC4B6", "#FF9BE0", "#FFE66B", "#FFF6E0", "spots bands:3 eyes lips:4 dorsal:3 sidefins tail" },
	Pupfish = { "#D9A066", "#FFFFFF", "#8F5F36", "#FF7F9C", "belly blaze eyes muzzle tongue:4 flop:3 feet:2" },
	MoonJellyfish = { "#D8F3FF", "#FFC1F0", "#8CC2FF", "dots cap:1 eyes smile skirt:3 tentacles:3" },
	Catfish = { "#FFA726", "#FFFFFF", "#E8601C", "#FF9DB0", "stripes:3 belly eyes muzzle whiskers cat:4 tail:3 feet:2" },
	BunnyRay = { "#FBFBFF", "#FFB0CB", "eyes muzzle:1 bunny sidefins feet tail:1" },
	HammerheadShark = { "#7D8C99", "#C9D3DB", "#56636E", "belly hammer:1 teeth:1 dorsal:3 sidefins:3 tail:3" },
	PeacockFish = { "#1F6FE0", "#2BE8D0", "#16806A", "#FFC93C", "belly:4 eyes beak:4 crest fan wings:4" },
	AzureReefDragon = { "#2A93F5", "#9FE6FF", "#FFD24D", "belly eyes snout:1 dragon:3 spikes:3 barbels:3 fins" },
	-- Shipwreck
	Barracuda = { "#B8CFE6", "#FFFFFF", "#4E5B70", "belly stripes:3 angry teeth:1 spikes:3 tail:3" },
	PollyParrot = { "#F2323C", "#2ECC55", "#FFD52E", "#FFFFFF", "half wide:4 bigbeak:3 crest:3 wings:2 feet:3" },
	BilgeRat = { "#8F90A3", "#FFA9C8", "#6C6D80", "#FFE45C", "eyes muzzle:1 whiskers:3 round tusks tail feet" },
	ElectricRay = { "#E0C246", "#FFF7B0!", "#8C7420", "spots:3 eyes smile bolt horns:2 sidefins:1 tail" },
	SeaGoat = { "#D9CBA6", "#FFFFFF", "#6B4A3D", "#36B5B0", "base:4 eyes muzzle beard ram:3 tail:4" },
	WalrusPirate = { "#94705F", "#F0DCC6", "#5C4035", "eyes muzzle tusks pirate sidefins:3" },
	KrakenSquid = { "#B3261E", "#FFB0A8", "#701410", "dots cap:3 angry:2 beak:3 fins:3 tentacles" },
	PhantomGalleonWhale = { "#8FE6F5", "#FFFFFF", "#2C5A78", "#FFE98A!", "base:3 grooves dots:4 eyes smile ship sidefins:3" },
	-- Midnight
	Lanternfish = { "#3D4FD0", "#7FF0FF!", "#28308A", "dots wide smile dorsal:3 sidefins:3 tail" },
	GlowBat = { "#7450D8", "#FFB0F0", "#4A2FA0", "#FFE45C!", "wide:4 fangs cat bat feet" },
	Owlfish = { "#9A6B45", "#F0D9A8", "#6B4430", "#FFA928", "belly dots:3 wide:2 beak:4 cat:3 wings:3 feet:4" },
	VampireSquid = { "#A81530", "#FF6F94", "#4A0F1C", "#6FF0FF!", "base:3 angry:4 fangs bigears tentacles skirt:3" },
	MoonWolf = { "#8FB4E8", "#EAF4FF", "#4A5F92", "#FFF3A0!", "belly eyes muzzle cat:3 moon:4 gem:4 feet:3" },
	SpermWhale = { "#6E7596", "#B9C2DC", "#4A5070", "#BDF2FF", "base eyes teeth spout:4 sidefins:3 tail:3" },
	NineTailFox = { "#FF9430", "#FFFFFF", "#8A5CF5", "#FFB8F5", "belly eyes muzzle cat:4 tails:3 feet:3" },
	EclipseSerpent = { "#22222E", "#FFE23F!", "#FF9A2E!", "veins:3 belt wide lips:1 rays horns:2" },
	-- Abyss
	Anglerfish = { "#6E4844", "#9FF6FF!", "#3B2624", "#B5796E", "dots:4 wide teeth:4 lure sidefins:4 spikes:3" },
	ArmadilloFish = { "#B08573", "#F5E3D8", "#7A5546", "rings:3 belly face eyes muzzle flop:3 feet" },
	RhinoFish = { "#6D9CCB", "#FFFFFF", "#46688F", "belt:3 eyes snout:1 nosehorn cat:3 feet:3" },
	DumboOctopus = { "#FF92D0", "#FFE6F7", "#E060AC", "dots eyes smile bigears tentacles skirt:3" },
	GoblinShark = { "#F09AA8", "#FFE3E3", "#C26478", "belly angry teeth:2 nosehorn:1 dorsal:3 sidefins:3" },
	ColossalSquid = { "#D81E62", "#FF9CC4", "#8A0F3C", "#FFD94F!", "dots cap:3 wide:4 smile fins tentacles" },
	ShadowPanther = { "#2B2547", "#9A5CF5", "#4DF0FF!", "stripes angry:3 muzzle:1 fangs cat gem:3 feet tail" },
	MedusaJelly = { "#17B557", "#7FF5A5", "#0E7A3C", "#B9BDC2", "face:4 angry:4 fangs snakes skirt:3 tentacles:4" },
	-- Twilight kings
	ElephantFish = { "#A3B4DC", "#FFB6D0", "#7088BC", "#FFFFFF", "eyes trunk:1 bigtusks bigears feet:4 tail:3" },
	Fangtooth = { "#5E3350", "#A05A86", "#38202F", "#FFD83F!", "spots:3 angry:4 teeth spikes:3 sidefins:2" },
	SeaLion = { "#F0B455", "#FFE9C0", "#A8501E", "#FFE066", "eyes muzzle whiskers mane:3 round:3 feet:3 tail:3" },
	GhostShark = { "#E6F6FF", "#8FF3FF!", "#A5BEF5", "grooves:3 angry teeth:1 dorsal:3 sidefins:3 tail:3" },
	GorillaGrouper = { "#456682", "#A9CBEA", "#26323F", "#FF9490", "belly face eyes lips:4 round:2 tuft:3 arms:3 feet:3" },
	BlueWhale = { "#2F78E8", "#BFE4FF", "#1C4CA0", "base grooves eyes smile spout sidefins:3 tail:3" },
	CrystalKraken = { "#6FE4FF", "#FFFFFF", "#2F9EDB", "#D8FCFF!", "dots:4 angry smile crest:4 gem tentacles:4" },
	RoyalGriffin = { "#E0A034", "#FFFFFF", "#FF9A2E", "#FFE23F", "cap wide:2 bigbeak:3 crown:4 plumes:2 feet:3" },
	-- Ice age
	Bonefish = { "#F5F2E6", "#3DE8F0!", "#CFC8AE", "#22232B", "half:4 ribs:1 skull dorsal:3 sidefins:3 tail:3" },
	MammothFish = { "#8A5238", "#FFFFFF", "#5A3020", "#D9A07A", "base:3 eyes trunk:1 bigtusks tuft:3 side:3 feet:2" },
	SabertoothFish = { "#E5A85A", "#FFFFFF", "#8A4E28", "stripes:3 belly eyes muzzle tusks cat:3 feet:2 tail:3" },
	DodoFish = { "#A9B8DA", "#EAF8FF", "#FFB52E", "#5FD3F5", "belly eyes bigbeak tuft wings:4 feet" },
	Megalodon = { "#4A5F86", "#D8E8F5", "#2E3D5C", "belly grooves:3 angry teeth dorsal:3 sidefins:3 tail:3" },
	AncientWhale = { "#2560A8", "#9FF0FF!", "#183F70", "#A9CBEA", "base:4 grooves:3 veins wide smile spikes sidefins:3" },
	Plesiosaur = { "#3FA35C", "#D5FF6B", "#FFE96B", "#1F6B3C", "belly dots:3 eyes snout:1 fangs spikes:3 sidefins:4" },
	TheForgottenOne = { "#FFFFFF", "#6FF5FF!", "#FF7BF5!", "#8A5CF5", "veins:4 angry:4 smile crest:3 plumes gem:2" },
	-- Magma
	MagmaNewt = { "#FF6A3D", "#FFE0A0", "#FFE23F!", "#3B2624", "belly dots:3 eyes smile fins:3 feet:4 tail:4" },
	CinderHog = { "#5E4238", "#E09A80", "#FF9A2E!", "#3B2624", "veins:3 eyes snout tusks side:2 spikes:3 feet:4" },
	ObsidianEel = { "#2A2A36", "#FF9A2E!", "#FF5A2E!", "veins:3 angry fangs crest fins:3 tail" },
	BlazeRooster = { "#FF6430", "#FFE23F", "#E8313A", "#FFB52E", "belly eyes beak:4 wattle:3 flame:3 wings:3 tails feet:4" },
	MagmaGolem = { "#543A34", "#FF9A2E!", "#7A5A52", "#FFE98A!", "veins angry:4 lips flame:2 arms:3 feet:3" },
	FireDrake = { "#D94A1E", "#FFB35A", "#4A2A24", "belly angry snout:2 fangs dragon:3 bat spikes" },
	PhoenixKoi = { "#FF8A1E", "#FFE23F!", "#F5305A", "belly eyes beak:2 crest:3 plumes flame:3 tails feet:2" },
	MoltenIfrit = { "#F0451E", "#FFE98A!", "#2E2A33", "base:3 belt:3 veins angry teeth:1 bull:3 flame:2 arms:3" },
	-- Frost
	PenguinFish = { "#34475C", "#FFFFFF", "#FFA928", "belly mask eyes beak tuft:3 wings:1 feet:3" },
	Snowpup = { "#FFFFFF", "#CFE6F5", "#9FB0C2", "#FF7F9C", "eyes muzzle:1 tongue:4 flop:3 tuft:2 feet:2" },
	IceNarwhal = { "#9FE0FC", "#FFFFFF", "#4FB3E8!", "belly eyes smile horn:3 spout sidefins:3 tail:3" },
	Yetifin = { "#FFFFFF", "#9FDFFF", "#5E7488", "belly face eyes fangs bull:3 tuft:1 arms:2 feet:2" },
	FrostWolf = { "#E3F2FD", "#FFFFFF", "#2E7BE8", "#7FF0FF!", "belly angry:4 muzzle cat:3 spikes:4 feet:3 tail:3" },
	IceWyvern = { "#81D0FA", "#FFFFFF", "#2E5FC0", "belly eyes snout:1 dragon:2 bat spikes feet:3" },
	FrostSerpent = { "#E1F5FE", "#6FEBFF!", "#2E6FD8", "rings:2 angry:3 snout:1 crest:3 fins:2 barbels:3" },
	Ymir = { "#A3D3F5", "#FFFFFF", "#2E5FC0", "#D8FCFF!", "belt:3 angry:4 beard crown:3 crest:4 arms:2" },
	-- Myth
	HippocampusFoal = { "#45CBE5", "#FFFFFF", "#1E8AA8", "belly eyes snout hair:3 cat:2 feet:3 tail:3" },
	AmphoraOctopus = { "#FF9070", "#FFFFFF", "#C23A22", "#FFD24D", "half belt:3 dots:4 eyes smile tentacles:3" },
	SirenBird = { "#F5B0DC", "#FFFFFF", "#A81E6A", "#FFD94F", "cap:3 belly eyes beak:4 crest:3 wings:3 tails:4 feet:4" },
	CyclopsFish = { "#7CC644", "#D5F58A", "#3E8A2A", "#FF9A2E", "spots one:4 teeth:1 horns:4 spikes:3 sidefins:3" },
	MinotaurShark = { "#6D4B40", "#B8937F", "#FFF6E0", "#FFC93C", "belt:4 angry:4 snout bull:3 side:1 arms:1 dorsal:2" },
	Cerberus = { "#2B2A38", "#FF3D66!", "#FFD24D", "belt:3 angry muzzle:1 fangs cat heads feet:3 tail:2" },
	Scylla = { "#168A7E", "#FFF07A!", "#0E5A54", "dots angry teeth:1 heads cat:3 tentacles" },
	TritonKing = { "#4FC3EE", "#FFFFFF", "#FFC93C", "#F5CBA0", "cap:2 face:4 eyes beard crown:3 belt:3 fins:2 tail:3" },
	-- Bones
	Skelefish = { "#F5F5E6", "#8DFF3F!", "#CFCFBC", "#22232B", "half:4 ribs:1 skull dorsal:3 sidefins:3 tail:2" },
	BonePiggy = { "#F5F5E6", "#8DFF3F!", "#FFB3D0", "#22232B", "half:4 ribs:1 skull snout:3 side:3 feet:3" },
	RibEel = { "#EDEDD8", "#3DF0D0!", "#A8A894", "#22232B", "half:4 ribs:1 skull crest fins tail" },
	SkeletonShark = { "#F2F2E2", "#3DF0D0!", "#BDBDAA", "#22232B", "half:4 ribs:1 skull teeth:1 dorsal sidefins:3 tail:2" },
	SkeletonCaptain = { "#F5F5E6", "#FFE23F!", "#5A2E3E", "#FFC93C", "half:3 belt:4 skull pirate arms:3 feet:4" },
	BoneDragon = { "#EDEDD8", "#3DF59A!", "#56564E", "#22232B", "half:4 ribs:1 skull dragon:3 bat spikes" },
	NecroKraken = { "#5D5D4A", "#A8FF3F!", "#38382C", "#F5F5E6", "face:4 skull bull:4 gem tentacles" },
	ReaperOfTheDeep = { "#2B2838", "#A8FF3F!", "#F0F0E4", "face:3 ribs:3 skull tuft:1 wings:1 gem" },
	-- Dragons
	DragonHatchling = { "#66C878", "#FFFFFF", "#2E8A48", "#FFF6B8", "half spots:3 half eyes snout:1 dragon:4 bat:4" },
	WyrmlingKoi = { "#FF7043", "#FFFFFF", "#FFD24D", "patches face eyes smile dragon:3 barbels:3 tail:3" },
	Lindworm = { "#8D6E63", "#FFE06B", "#4A362F", "belly rings:3 angry snout:1 fangs dragon:3 fins:2 spikes:3" },
	SeaWyvern = { "#26A69A", "#B0F5EA", "#136B64", "#FFE06B", "belly eyes snout crest:3 bat:2 barbels:4 feet:4" },
	Quetzalcoatl = { "#17C95C", "#FFE23F", "#F0303C", "#3DF0F0!", "belly angry snout crest:3 plumes:3 gem:4 tails:3" },
	Hydra = { "#2E9138", "#C5F03F", "#FFE23F", "belly spots eyes snout:1 heads:3 spikes:3 feet:1" },
	ElderSeaDragon = { "#1F6BD0", "#A9D8FF", "#FFC93C", "#FFFFFF", "belly dots:4 angry:4 snout barbels:3 beard:4 antlers:3 fins:3" },
	Bahamut = { "#FFD658", "#FFFFFF", "#FF8A2E", "#4DF0FF!", "belly angry:4 snout dragon halo:2 bat:2 feet:3 gem:4" },
	-- Storm
	StormPuffin = { "#263848", "#FFFFFF", "#FF7A2E", "#FFE23F!", "belly mask eyes bigbeak:3 star:4 wings:1 feet:3" },
	ThunderGoat = { "#A3A6B4", "#FFFFFF", "#4F9EF5", "#FFE23F!", "eyes muzzle beard ram:4 tuft:3 bolt:4 feet:3" },
	RuneRaven = { "#262633", "#4DF0FF!", "#6E7488", "veins angry bigbeak:3 crest:1 wings:1 tails" },
	Sleipnir = { "#F2F5FA", "#BFD0E8", "#4DF0FF!", "#2E5FC0", "belt:4 bolt:4 eyes snout hair:3 cat:2 feet:4" },
	Valkyrie = { "#CFDCE8", "#FFD9B8", "#FFC93C", "#FFFFFF", "face eyes smile mane:3 plumes:4 belt:3 bolt:3 bull:4" },
	Fenrir = { "#3E4E5C", "#8A9AA8", "#4DDCFF!", "#22232B", "belly veins:3 angry:3 muzzle fangs cat:3 spikes:3 feet:4" },
	StormRoc = { "#4A5F70", "#FFE23F!", "#FFC93C", "#2E6FE0", "stripes:4 angry bigbeak:3 crest:4 plumes tails:4 feet:3" },
	Jormungandr = { "#1F7030", "#A0E05A", "#FFE06B", "#2E8AF0", "half:4 spots angry:3 snout fangs crest:3 fins:4 spikes:3" },
	-- Stars
	StarBunny = { "#DDB8F2", "#FFFFFF", "#FFF07A!", "belly dots:3 eyes muzzle holdstar:3 bunny feet" },
	CometKoi = { "#5E9EF5", "#FFFFFF", "#FFD658", "#BDF2FF!", "patches eyes smile barbels:3 dorsal:3 sidefins:4 tails:4" },
	NebulaJelly = { "#DB3DF5", "#4DF0FF!", "#8A2BE8", "dots eyes smile skirt tuft tentacles:3" },
	LunarOwl = { "#C2D3F0", "#FFFFFF", "#6478E0", "#FFF3B8!", "belly dots:3 wide:2 beak:4 cat:3 wings:3 moon:4" },
	Qilin = { "#FFD24D", "#FFF6D0", "#F0552E", "#4DE8F5!", "dots:3 eyes snout hair:3 antlers:4 feet:4 tail:3" },
	StarPegasus = { "#FFFFFF", "#CBAEFF", "#B98AF5", "#FFF3A0!", "dots:4 eyes snout hair:3 cat plumes star:4 feet" },
	GalaxyWhale = { "#2B2F9E", "#FF7BF5!", "#4DF0FF!", "#FFFFFF", "dots spots:1 dots:3 grooves eyes smile crest:2 sidefins" },
	Ryujin = { "#FFFFFF", "#FFE3A8", "#FFC93C", "#C95CF5", "rings:4 angry:3 snout barbels:3 antlers:3 fins:4 spikes:4" },
	-- Dreams
	Eyefish = { "#3B22A8", "#8DFF3F!", "#7A50F0", "spots:3 one lips:1 lure:2 sidefins tail" },
	VoidPiglet = { "#5A22B0", "#8DFF3F!", "#2A1458", "#FF8AF0!", "patches:3 wide:2 third:4 snout side:3 horns:2 feet" },
	FacelessEel = { "#26263A", "#B0A8D8", "#7A3DF5!", "#FF8AF0", "face rings:3 sleepy:4 crest:3 fins:3 tail:3" },
	BrainJelly = { "#FF9CCB", "#B5FF3F!", "#E06AA5", "stripes:3 grooves:3 eyes smile skirt:3 tentacles" },
	VoidWatcher = { "#4A2070", "#A8FF3F!", "#26183C", "#FF8AF0!", "half:3 veins one smile horns:4 arms:3" },
	ElderKraken = { "#5E28B5", "#A8FF3F!", "#26124E", "cap:3 veins angry teeth:1 crest:3 gem tentacles" },
	Leviathan = { "#1A5AC0", "#8DFF3F!", "#14182E", "#4FB0FF", "belly:4 veins angry teeth:4 dragon:3 spikes:3 fins:3" },
	TheDreamer = { "#2A8A46", "#A8FF3F!", "#173B24", "#5ED07A", "dots angry feelers:4 horns:3 bat:4 gem feet:3" },
	-- Christmas event
	ArcticFoxfin = { "#FFFFFF", "#D3ECFF", "#7FC4F5", "#FFB0CB", "eyes muzzle:1 cat:4 belt:3 dots:2 feet:3 tail:2" },
	BlizzardYak = { "#DDEBFA", "#7FF0FF!", "#46618F", "#FFD24D", "bolt:2 eyes snout:3 bull:3 tuft:1 beard:1 feet:3" },
	CandyCaneEel = { "#FFFFFF", "#E8313A", "#1E9E4A", "candy eyes lips holly" },
	CandyWyvern = { "#FFFFFF", "#E8313A", "#1E9E4A", "#FFA9C0", "candy face:1 eyes snout:4 dragon bat:3 feet:3" },
	CarolPenguin = { "#2C3478", "#FFFFFF", "#FFA928", "#E8313A", "belly mask eyes beak flop:4 wings:1 feet:3 belt:4" },
	ChristmasTree = { "#1E9E4A", "#17803A", "#FFF07A!", "#7A4A2A", "rings base:4 eyes smile bulbs star:3" },
	CoalCroc = { "#33333F", "#FF8A2E!", "#22222B", "#FFD24D", "veins wide:4 teeth:1 santa spikes:3" },
	CocoaHippo = { "#94604A", "#B8806A", "#E8313A", "#FFFFFF", "half:3 belt:4 eyes snout tusks round:2 horn:3" },
	ElfOtter = { "#7A5040", "#E5C9A5", "#1E9E4A", "#E8313A", "belly eyes muzzle hat:3 belt:4 tail:1 feet:3" },
	FrostLeviathan = { "#3D8EF0", "#BFF5FF!", "#FFFFFF", "#1E5AB8", "dots:4 angry:2 snout beard:3 santa spikes" },
	GiftTurtle = { "#6FD450", "#E8313A", "#FFD24D", "#FFFFFF", "half:2 belt:3 eyes smile santa sidefins:1 feet:1" },
	GingerbreadCrab = { "#C2783C", "#FFFFFF", "#E8313A", "rings eyes smile bulbs arms:1 sidefins:1" },
	GoldenBellTurtle = { "#2EA8AE", "#FFD24D", "#E8313A", "#FFF3B8", "half belt:4 eyes smile bow:3 sidefins:1 feet:1" },
	JingleJelly = { "#FFD24D", "#E8313A", "#D99A1E", "eyes smile holly skirt:3 tentacles bulbs" },
	KrampusGoatfish = { "#33304A", "#E8313A!", "#D9C9A5", "#FFD24D", "angry snout:1 tongue ram:3 horns:3 belt:4 bulbs feet:1" },
	LanternAngler = { "#4A3490", "#FFE23F!", "#22222E", "#8A6AF0", "eyes teeth:4 lure bulbs sidefins:4" },
	MistletoeKraken = { "#2A8A6A", "#5EE8B5", "#E8313A", "#FFFFFF", "dots:3 angry:4 smile holly tentacles" },
	Moosewhal = { "#5E8AC8", "#DCEBFA", "#D9C09A", "#E8313A", "belly eyes snout horn:4 antlers:3 bulbs sidefins" },
	NorthStarWhale = { "#2B2F8A", "#FFF3A0!", "#8A9CF5", "#6A4DF0", "dots grooves:3 eyes smile hat:4 star:2 sidefins:3" },
	NutcrackerShark = { "#6480AE", "#FFFFFF", "#E8313A", "#FFC93C", "half:3 belt:4 angry teeth crown:4 dorsal:1 arms:3" },
	OrnamentSeal = { "#8FAEDA", "#FFFFFF", "#E8313A", "#FFC93C", "belly eyes muzzle whiskers hat:3 sidefins:1 tail:1" },
	PolarBearwhale = { "#FFFFFF", "#E3F2FD", "#E8313A", "#BFE9FF", "belt:3 eyes muzzle:2 round:4 spout:4 feet:4" },
	Reinfish = { "#8A5A34", "#E5C9A5", "#E8313A", "belly belt:3 eyes muzzle rednose:3 antlers:2 side:1 tail:2" },
	SantaClownfish = { "#FF7A1A", "#FFFFFF", "bands eyes smile santa beard sidefins tail" },
	SkeleReindeer = { "#F2F5F5", "#7FF5E8!", "#E8313A", "#22232B", "half:4 ribs:1 skull rednose:3 antlers:1 belt:3" },
	SleighWalrus = { "#94705F", "#F0DCC6", "#E8313A", "#FFD24D", "half:3 belt:4 eyes muzzle tusks santa feet:4" },
	SnowOwlfish = { "#F5FAFF", "#BFD8F0", "#FFA928", "#5EB5F5", "dots wide:3 beak:3 hat:4 wings:2 feet:3" },
	SnowmanPuffer = { "#F5FAFF", "#E8313A", "#FF8A2E", "#7A4A2A", "belt eyes carrot:3 tophat sidefins:4" },
	StarlightStag = { "#3A2E9E", "#FFF3A0!", "#FFFFFF", "#E8313A", "dots belt:4 eyes muzzle:1 antlers:3 side:1 feet:2" },
	SugarplumUnicorn = { "#F0E0FF", "#C59BFF", "#FF8AE8", "#7FF0F5!", "spots:2 eyes snout horn:3 hair:3 cat:3 plumes:4 feet" },
	TinselDragon = { "#1E9E4A", "#8AE08A", "#FFD24D", "#E8313A", "belt:3 eyes snout dragon:3 star:3 bat:4 bulbs feet:3" },
	WreathRay = { "#1E8A45", "#FFFFFF", "#E8313A", "rings:3 eyes smile bow:3 bulbs sidefins" },
	YuleLogSalamander = { "#6B4636", "#FFFFFF", "#FF6A3D", "#FFE23F!", "cap face:3 dots:4 eyes smile flame:3 holly feet:3" },
	-- Christmas Egg animals (the bought egg hides them: these are for any other way to get one)
	EggElfFox = { "#FF9430", "#FFFFFF", "#1E9E4A", "#E8313A", "belly eyes muzzle flop:1 hat:3 belt:4 feet:3 tail:4" },
	EggNutcrackerLion = { "#F0B455", "#FFE9C0", "#D9821E", "#2E6FE0", "half:4 belt:2 eyes muzzle mane:3 crown:3 arms:2" },
	EggGingerbreadGriffin = { "#C2783C", "#FFFFFF", "#FFA928", "#E8313A", "cap eyes beak:3 wattle:4 plumes holly feet:2" },
	EggHollyDragon = { "#D4222E", "#FFFFFF", "#FFC93C", "#1E9E4A", "belly angry snout:1 dragon:3 bat:4 holdstar:3 feet:3" },
	EggFrostPanther = { "#2B2F8A", "#FFFFFF", "#7FF0FF!", "#C59BFF", "dots angry:3 muzzle:1 fangs cat:4 spikes:3 feet:3" },
	EggSantaBear = { "#8A5A3C", "#FFFFFF", "#E8313A", "#22232B", "half:3 belt:4 eyes muzzle beard round:1 santa feet:4" },
}

-- balance test: the stand-in fish of regions 17-20 use the egg of the fish they borrow
EggLooks.CrystalCometKoi = EggLooks.CometKoi
EggLooks.CrystalNebulaJelly = EggLooks.NebulaJelly
EggLooks.CrystalLunarOwl = EggLooks.LunarOwl
EggLooks.CrystalIceWyvern = EggLooks.IceWyvern
EggLooks.CrystalStarPegasus = EggLooks.StarPegasus
EggLooks.CrystalGalaxyWhale = EggLooks.GalaxyWhale
EggLooks.CrystalYmir = EggLooks.Ymir
EggLooks.CrystalRyujin = EggLooks.Ryujin
EggLooks.ClockworkMinotaurShark = EggLooks.MinotaurShark
EggLooks.ClockworkSkeletonShark = EggLooks.SkeletonShark
EggLooks.ClockworkCyclopsFish = EggLooks.CyclopsFish
EggLooks.ClockworkLindworm = EggLooks.Lindworm
EggLooks.ClockworkScylla = EggLooks.Scylla
EggLooks.ClockworkTheForgottenOne = EggLooks.TheForgottenOne
EggLooks.ClockworkElderSeaDragon = EggLooks.ElderSeaDragon
EggLooks.ClockworkBahamut = EggLooks.Bahamut
EggLooks.AngelThunderGoat = EggLooks.ThunderGoat
EggLooks.AngelRuneRaven = EggLooks.RuneRaven
EggLooks.AngelValkyrie = EggLooks.Valkyrie
EggLooks.AngelQilin = EggLooks.Qilin
EggLooks.AngelTritonKing = EggLooks.TritonKing
EggLooks.AngelFenrir = EggLooks.Fenrir
EggLooks.AngelStormRoc = EggLooks.StormRoc
EggLooks.AngelJormungandr = EggLooks.Jormungandr
EggLooks.DoomFireDrake = EggLooks.FireDrake
EggLooks.DoomCerberus = EggLooks.Cerberus
EggLooks.DoomHydra = EggLooks.Hydra
EggLooks.DoomBoneDragon = EggLooks.BoneDragon
EggLooks.DoomNecroKraken = EggLooks.NecroKraken
EggLooks.DoomReaperOfTheDeep = EggLooks.ReaperOfTheDeep
EggLooks.DoomElderKraken = EggLooks.ElderKraken
EggLooks.DoomTheDreamer = EggLooks.TheDreamer

return EggLooks
