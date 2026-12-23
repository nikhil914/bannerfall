class_name Strings
extends RefCounted
## Every player-facing line of the app, in one place for later translation.

const TAGLINE: String = "Hire a warband, set the lines and hold for ten rounds."
const NEW_CAMPAIGN: String = "New campaign"
const CONTINUE: String = "Continue"
const CONTINUE_DETAIL: String = "Round %d of %d · %d banners · %d gold"
const DAILY: String = "Daily war · %s"
const DAILY_DONE: String = "Daily war done: %d of %d battles"
const DAILY_TITLE: String = "Daily war"
const REPLACE_TITLE: String = "Start a new campaign?"
const REPLACE_BODY: String = "Your saved campaign at round %d will be lost."
const REPLACE_YES: String = "Start new"
const KEEP: String = "Keep it"
const RECORDS: String = "Campaigns won %d of %d · Best %d battles"
const NO_RECORDS: String = "No campaigns yet"
const HELP: String = "How to play"
const SETTINGS: String = "Settings"
const BACK: String = "Back"
const MENU: String = "Menu"
const QUIT_TITLE: String = "Quit Bannerfall?"
const QUIT_BODY: String = "Your campaign is saved."
const KEEP_PLAYING: String = "Keep playing"
const QUIT: String = "Quit"

const ON: String = "On"
const OFF: String = "Off"
const SOUND: String = "Sound"
const VIBRATION: String = "Vibration"
const REDUCE_MOTION: String = "Reduce motion"
const BATTLE_SPEED: String = "Battle speed"
const SPEED_NAMES: Array[String] = ["Normal", "Fast"]
const GRAPHICS: String = "Graphics"
const GRAPHICS_NAMES: Array[String] = ["Auto", "High", "Medium", "Low", "Simple board"]
const BANNER_PATTERNS: String = "Banner patterns"
const SHAKE: String = "Shake"
const SHAKE_NAMES: Array[String] = ["Off", "Low", "Full"]
const SIMPLE_ASK: String = "Use the simple board?"
const SIMPLE_BODY: String = "The 3D field runs slowly on this phone. The simple board plays the same and is lighter. You can change it in Settings."
const SIMPLE_YES: String = "Use simple board"
const SIMPLE_KEEP: String = "Keep 3D"
const PERF_LINE: String = "%d fps · %d draws · %d tris"
const TEXT_SIZE: String = "Text size"
const TEXT_SIZE_NAMES: Array[String] = ["Normal", "Large", "Larger"]
const TIPS: String = "Tips"
const TIPS_AGAIN: String = "Show again"
const TIPS_RESET: String = "Tips will show again in your next campaign."
const PRIVACY: String = "Privacy policy"
const PRIVACY_OPEN: String = "Open"
const PRIVACY_URL: String = "https://nikhil914.github.io/bannerfall/privacy/"
const RESET_RECORDS: String = "Reset records"
const RESET_ASK: String = "Reset all records and daily results?"
const RESET_BODY: String = "Your saved campaign stays."
const RESET_YES: String = "Reset"
const RESET_DONE: String = "Records reset."
const CANCEL: String = "Cancel"

const ROUND_TITLE: String = "Round %d of %d"
const ROUND_SHORT: String = "Round %d"
const GOLD: String = "%d gold"
const GOLD_SPOKEN: String = "%d gold"
const BANNERS_SPOKEN: String = "%d of %d banners standing"
const ROUNDS_SPOKEN: String = "Round %d of %d, %d won, %d lost"
const RAISED: String = "Raised: %s"
const ENEMY_ZONE: String = "Enemy · round %d"
const FRONT: String = "Front"
const BACK_ROW: String = "Back"
const BENCH: String = "Bench"
const FIGHT: String = "Fight"
const REROLL: String = "Reroll"
const REROLL_SPOKEN: String = "Reroll the shop for %d gold"
const SELL: String = "Sell +%d"
const SELL_ZONE: String = "Drop here to sell for %d gold"
const MERGE_TAG: String = "Merge!"
const MERGE_SPOKEN: String = ", merges three"
const COPIES_SPOKEN: String = ", you have %d"
const BANNERS_RAISED_SPOKEN: String = ". Raised: %s"
const NEED_GOLD: String = "Need %d"
const BUY_SPOKEN: String = "Hire %s, %s, %d gold"
const BUY_SHORT_SPOKEN: String = "%s, %d gold, not enough gold"
const SKIP: String = "Skip"
const SPEED_1: String = "1x"
const SPEED_2: String = "2x"
const SPEED_SPOKEN: String = "Battle speed %s"
const CONTINUE_BATTLE: String = "Continue"
const FIGHTING: String = "Fighting"
const SIDE_YOURS: String = "Your warband"
const SIDE_ENEMY: String = "Enemy"
const IDLE_LINE: String = "Hire units, place them, then fight."
const FULL: String = "No room. Sell or merge a unit first."
const MERGED: String = "%s reached %d stars!"
const VICTORY: String = "Victory"
const DEFEAT: String = "Defeat"
const DRAW: String = "Draw"
const DRAW_NOTE: String = "A draw counts as a defeat."
const BANNER_FALLS: String = "A banner falls. %d left."
const LAST_BANNER: String = "Your last banner falls."
const ROUND_WON_LINE: String = "%d of %d banners still stand."
const RAISE_TITLE: String = "Raise a banner"
const RAISE_LINE: String = "It lasts the whole war."
const RAISE_SPOKEN: String = "Raise %s: %s"

const END_WON: String = "The line held"
const END_LOST: String = "The banners fell"
const END_STARS_NOTE: String = "One star for each banner kept"
const END_BATTLES: String = "Battles won: %d of %d"
const END_BANNERS: String = "Banners raised: %s"
const END_NONE: String = "none"
const END_RECORD: String = "New best!"
const END_BEST: String = "Best so far: %d battles"
const COPY_RESULT: String = "Copy result"
const COPIED: String = "Copied"
const SHARE_LINE: String = "Bannerfall daily %s: %d/%d battles, %d/%d banners"

const STAR: String = "star"
const STARS: String = "stars"
const STARS_SPOKEN: String = "%d of %d stars"

const ZONE_ENEMY: String = "Enemy"
const ZONE_YOURS: String = "Your"
const SLOT_FIELD: String = "%s %s row, column %d"
const SLOT_BENCH: String = "Bench, place %d"
const SLOT_EMPTY: String = "empty"
const SLOT_UNIT: String = "%s, %d %s, %s"
const SLOT_SELECTED: String = "selected"
const SLOT_HINT_MOVE: String = "Activate to move the selected unit here"

const INSPECT_STATS: String = "Health %d · Attack %d\nReach %d · %.1f hits a second"
const ROLE_TANK: String = "Tank: stands in front and soaks hits"
const ROLE_RANGED: String = "Ranged: hits from anywhere"
const ROLE_SPLASH: String = "Splash: also burns units beside the target"
const ROLE_HEALER: String = "Healer: mends the most hurt ally"
const ROLE_ASSASSIN: String = "Assassin: strikes the back row first"
const ROLE_PIERCE: String = "Pierce: also hits the unit behind"
const ROLE_NAMES: Array[String] = ["tank", "ranged", "splash", "healer", "assassin", "pierce"]

const TIP_BUY: String = "Tap a unit to hire it"
const TIP_PLACE: String = "Drag it into your front row"
const TIP_FIGHT: String = "Fight when your line is ready"
const TIP_LIVES: String = "Lose a battle and a banner falls. Keep one to win."
const TIP_MERGE: String = "Three of the same unit merge into a stronger one"
const TIP_BANNER: String = "Raise a banner. It lasts all war."

const HELP_CARDS: Array = [
	["Hire and place", "Spend gold on units in the shop. Drag them from the bench into your front or back row."],
	["Rows and reach", "Front rows fight first. Reach says how many rows a unit can hit across. When a front row falls, the back row steps up."],
	["Merge three", "Three copies of a unit at the same star merge into one with 2 stars. Three of those make 3 stars."],
	["Banners", "After rounds 3 and 6, raise one of two banners. Each makes some roles stronger for the rest of the war."],
	["Ten rounds", "Every lost battle or draw takes a banner. Win round 10 with at least one banner left. Each banner kept is a star."],
]
const HELP_UNITS: String = "Units"
const HELP_KEYS: String = "Keys"
const HELP_KEYS_TEXT: String = "1 to 4 hire · R reroll · F fight · S sell · Space skip battle · Tab and arrows pick a place · Enter move · Esc back"
const CLOSE: String = "Close"

const STREAK: String = "Streak %d"
const STREAK_LINE: String = "Streak %d · best %d · %d days played"
const STREAK_FROZE: String = "Your streak was kept with a freeze."
const STREAK_FREEZES: String = "%d of 2 freezes ready"
const DAILY_STREAK: String = "Daily war · %s · streak %d"
const DAILY_PRACTICE: String = "Past dailies"
const DAILY_PRACTICE_LINE: String = "Practice any of the last 7 daily wars. Results stay as they were."
const PRACTICE: String = "Practice"
const WELCOME_BACK: String = "Welcome back. Today's war is ready."

const GOALS_TITLE: String = "Today's goals"
const GOALS_ALL: String = "All of today's goals done!"
const GOAL_DONE: String = "Goal done: %s"
const GOAL_SWAP: String = "Swap"
const GOAL_SWAP_SPOKEN: String = "Swap goal: %s"
const GOAL_SPOKEN: String = "%s, %d of %d"
const GOAL_DONE_SPOKEN: String = "%s, done"
const GOALS_NOTE: String = "One free swap a day. New goals at midnight."
const GOALS: Dictionary = {
	"star2": "Make a 2 star unit",
	"merges": "Merge 3 times",
	"win_small": "Win a battle with 3 units or fewer",
	"round5": "Win round 5",
	"wins": "Win 4 battles",
	"hire": "Hire 10 units",
	"banner": "Raise a banner",
	"war": "Finish a war",
	"flawless": "Win a battle without losing a unit",
	"full_front": "Win with your whole front row filled",
}

const LOOKS: String = "Looks"
const LOOKS_LINE: String = "Earned by playing. Tap one you have to use it."
const LOOK_KINDS: Dictionary = {"field": "Field", "base": "Bases", "banner": "Banners", "paint": "Paint"}
const LOOK_DEFAULTS: Dictionary = {"field": "Spring field", "base": "Plain bases", "banner": "Plain banners", "paint": "Clay paint"}
const LOOK_NAMES: Dictionary = {
	"field_autumn": "Autumn field",
	"field_snow": "Snow field",
	"base_ring": "Ringed bases",
	"base_gold": "Gilded bases",
	"banner_chevron": "Chevron banners",
	"banner_tower": "Tower banners",
	"paint_bright": "Bright paint",
	"paint_bronze": "Bronze paint",
}
const LOOK_HOW: Dictionary = {
	"field_autumn": "Win 15 battles",
	"field_snow": "Finish 8 wars",
	"base_ring": "Finish all daily goals on 2 days",
	"base_gold": "Win a war",
	"banner_chevron": "Finish 3 daily wars",
	"banner_tower": "Win 40 battles",
	"paint_bright": "Finish all daily goals on 5 days",
	"paint_bronze": "Make a 3 star unit",
}
const LOOK_IN_USE: String = "In use"
const LOOK_USE: String = "Use"
const LOOK_PROGRESS: String = "%s · %d of %d"
const LOOK_SPOKEN: String = "%s, %s"
const NEW_LOOK: String = "New look: %s"
const NEXT_LOOK: String = "Next look: %s · %d of %d"
const CODEX: String = "Unit book"
const CODEX_LINE: String = "Best star %d · best war %d battles"
const CODEX_NONE: String = "Not hired yet"

const RECORDS_TITLE: String = "Records"
const STATS: String = "Stats"
const STAT_ROWS: Array = [
	["Days played", "days"],
	["Wars finished", "wars"],
	["Wars won", "wars_won"],
	["Battles won", "rounds_won"],
	["Daily wars", "dailies"],
	["Units hired", "hires"],
]
const STAT_STREAK: String = "Streak"
const STAT_BEST_STREAK: String = "Best streak"
const STAT_BEST_WAR: String = "Best war"
const STAT_BEST_WAR_VALUE: String = "%d of %d battles"
const STAT_FEWEST: String = "Fewest banners lost"
const STAT_FAVOURITE: String = "Favourite unit"
const STAT_NONE: String = "-"
const ACHIEVEMENTS_TITLE: String = "Achievements"
const ACHIEVED: String = "Achievement: %s"
const ACHIEVEMENT_PROGRESS: String = "%d of %d"
const ACHIEVEMENTS: Dictionary = {
	"battles_10": ["Holding the line", "Win 10 battles"],
	"battles_50": ["Seasoned", "Win 50 battles"],
	"battles_200": ["Old guard", "Win 200 battles"],
	"wars_1": ["First war", "Finish a war"],
	"wars_10": ["Campaigner", "Finish 10 wars"],
	"wars_50": ["Long service", "Finish 50 wars"],
	"victory_1": ["The line held", "Win a war"],
	"victory_5": ["Banner keeper", "Win 5 wars"],
	"victory_20": ["Hall of banners", "Win 20 wars"],
	"hire_50": ["Recruiter", "Hire 50 units"],
	"hire_200": ["Quartermaster", "Hire 200 units"],
	"star3": ["Three stars", "Make a 3 star unit"],
	"perfect": ["Not a thread lost", "Win a war with all 3 banners"],
	"few": ["Few but bold", "Win a battle with 2 units or fewer"],
	"dailies_7": ["Regular", "Finish 7 daily wars"],
}
const HISTORY: String = "Last wars"
const HISTORY_ROW: String = "%s · %d of %d battles · seed %d"
const HISTORY_DAILY: String = "daily"
const HISTORY_EMPTY: String = "Finished wars show here."
const REPLAY: String = "Replay"
const REPLAY_SPOKEN: String = "Replay the war with seed %d"
const NEW_WAR: String = "New war"
const REPLAY_WAR: String = "Replay this war"
const STEP_HERE: String = "A good place to stop. Your records are saved."
const FIRST_WAR_DONE: String = "Daily wars, goals and looks are now open."
