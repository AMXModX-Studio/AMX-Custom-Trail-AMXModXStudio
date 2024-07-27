#include <amxmodx>
#include <amxmisc>
#include <reapi>

#define AUTHOR "NightMira"
#define VERSION "0.1"
#define PLUGIN "[ReAPI] Player Trail"

new const SPRITES_PER_PAGE = 7;

new const CUSTOM_SPRITES_DIR[] = "player_trail";
new const CUSTOM_SPRITES_FILE[] = "player_trail.ini";

new const MENU_MAIN_ID[] = "Main Menu"
new const MENU_SPRITES_ID[] = "Sprites Menu"

enum _: eSpriteData {
	eSpritePath[MAX_NAME_LENGTH],
	eSpriteName[MAX_NAME_LENGTH]
};

enum _: ePlayerData {
	eEnable,
	eSprite,
	eSpriteColors[3],
	eSpriteLife,
	eSpriteSize,
	eSpriteBrightness
};

new g_sPlayerSprite[MAX_PLAYERS + 1][ePlayerData];

enum _: eCvars {
	eColorRed,
	eColorGreen,
	eColorBlue,
	eLife,
	eSize,
	eBright
};
new g_iCvars[eCvars];

enum _: eColors {
	eWhite,
	eRed,
	eOrange,
	eYellow,
	eGreen,
	eOceane,
	eBlue,
	ePurple
};
enum _: eColorData {
	eColorName[MAX_NAME_LENGTH],
	eRed,
	eGreen,
	eBliue,
};
new g_iDataColors[eColors][eColorData];

new Array:g_aMenuItems[MAX_PLAYERS + 1], g_iMenuPosition[MAX_PLAYERS + 1];
new Array:g_aSprites;

public plugin_precache() {
	register_plugin(PLUGIN, VERSION, AUTHOR);

	g_aSprites = ArrayCreate(eSpriteData, 0);

	new sPath[MAX_RESOURCE_PATH_LENGTH];
	get_localinfo("amxx_configsdir", sPath, charsmax(sPath));
	formatex(sPath, charsmax(sPath), "%s/%s", sPath, CUSTOM_SPRITES_DIR);

	if(!dir_exists(sPath))
		mkdir(sPath);

	formatex(sPath, charsmax(sPath), "%s/%s", sPath, CUSTOM_SPRITES_FILE);

	if(file_exists(sPath)) {
		new hFile = fopen(sPath, "rt");
		if(hFile) {
			new iLine = 0;
			new sBuffer[128];
			new sSpritePath[MAX_NAME_LENGTH];
			new sSpriteName[MAX_NAME_LENGTH];

			while(!feof(hFile)) {
				iLine++;
				new sSprite[MAX_RESOURCE_PATH_LENGTH];
				fgets(hFile, sBuffer, charsmax(sBuffer));
				trim(sBuffer);

				if(sBuffer[0] == EOS || sBuffer[0] == ';') continue;
				
				if(parse(sBuffer, 
						sSpritePath, charsmax(sSpritePath),
						sSpriteName, charsmax(sSpriteName)
					) == 5) {

					formatex(sSprite, charsmax(sSprite), "sprites/%s/%s.spr", CUSTOM_SPRITES_DIR, sSpritePath);
					if(file_exists(sSprite)) {
						if(sSpriteName[0]) {
							precache_model(sSprite);

							new sSpriteData[eSpriteData];
							sSpriteData[eSpritePath] = sSpritePath;
							sSpriteData[eSpriteName] = sSpriteName;
							ArrayPushArray(g_aSprites, sSpriteData);
						}
						else {
							log_amx("[WARNING] No Name for Sprite '%s'.", sSpritePath);
						}
					}
					else {
						log_amx("[WARNING] Sprite '%s' not found.", sSpritePath);
					}
				}
			}
		}
	}
	else {
		set_fail_state("[PT] File '%s' not found!", sPath);
	}
	new i = ArraySize(g_aSprites);
	server_print("[PT] Load %d Sprites", i);
	@GetColors();
}

public @GetColors() {
	g_iDataColors[eWhite][eColorName] = "Белый";
	g_iDataColors[eWhite][eRed] = 255;
	g_iDataColors[eWhite][eGreen] = 255;
	g_iDataColors[eWhite][eBlue] = 255;
	
}

public plugin_init() {
	new const cmds[][] = {
		"say /trail", "say_team /trail", "trail"
	};
	for(new i = 0; i < sizeof(cmds); i++) {
		register_clcmd(cmds[i], "@Command_Menu");
	}
	for (new i = 1; i <= MaxClients; i++) {
		g_aMenuItems[i] = ArrayCreate(1, 0);
	}

	register_dictionary("player_trail.txt");

	register_menucmd(register_menuid(MENU_MAIN_ID), 1023, "@Handel_MainMenu");
	register_menucmd(register_menuid(MENU_SPRITES_ID), 1023, "@Handel_SpritesMenu");
}

public plugin_cfg() {
	register_cvar("pt_color_red", "255");
	register_cvar("pt_color_green", "255");
	register_cvar("pt_color_blue", "255");
	register_cvar("pt_color_life", "25");
	register_cvar("pt_color_size", "255");
	register_cvar("pt_color_bright", "255");

	new sCfgDir[64];
	get_localinfo("amxx_configsdir", sCfgDir, charsmax(sCfgDir));
	server_cmd("exec %s/%s/%s.cfg", sCfgDir, CUSTOM_SPRITES_DIR, CUSTOM_SPRITES_DIR);
	set_task(0.1, "@GetCvars");
}

public @GetCvars() {
	g_iCvars[eColorRed] = get_cvar_num("pt_color_red");
	g_iCvars[eColorGreen] = get_cvar_num("pt_color_green");
	g_iCvars[eColorBlue] = get_cvar_num("pt_color_blue");
	g_iCvars[eLife] = get_cvar_num("pt_color_life");
	g_iCvars[eSize] = get_cvar_num("pt_color_size");
	g_iCvars[eBright] = get_cvar_num("pt_color_bright");
}

public client_putinserver(iPlayer) {
	g_sPlayerSprite[iPlayer][eEnable] = false;
	g_sPlayerSprite[iPlayer][eSprite] = 0;
	g_sPlayerSprite[iPlayer][eSpriteColors][0] = g_iCvars[eColorRed];
	g_sPlayerSprite[iPlayer][eSpriteColors][1] = g_iCvars[eColorGreen];
	g_sPlayerSprite[iPlayer][eSpriteColors][2] = g_iCvars[eColorBlue];
	g_sPlayerSprite[iPlayer][eSpriteLife] = g_iCvars[eLife];
	g_sPlayerSprite[iPlayer][eSpriteSize] = g_iCvars[eSize];
	g_sPlayerSprite[iPlayer][eSpriteBrightness] = g_iCvars[eBright];
}
