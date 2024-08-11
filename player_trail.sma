#include <amxmodx>
#include <amxmisc>
#include <fakemeta>
#include <reapi>

#define AUTHOR "NightMira"
#define VERSION "0.4.12"
#define PLUGIN "[ReAPI] Player Trail"

#define TIME_POSITION_CHECK 5.0
#define TIME_POSITION_TASK 3.0
#define INDEX_POSITION_TASK 129910

new const SPRITES_PER_PAGE = 7;

new const CUSTOM_SPRITES_DIR[] = "player_trail";
new const CUSTOM_SPRITES_FILE[] = "player_trail.ini";

new const MENU_MAIN_ID[] = "Main Menu"
new const MENU_SPRITES_ID[] = "Sprites Menu"

new g_iDataSpritesDefault[][][MAX_NAME_LENGTH] = {
	{"sprites/logo.spr", "Логотип"},
	{"sprites/laserbeam.spr", "Линия"},
	{"sprites/lgtning.spr", "Ток"}
};

enum _: eSpriteData {
	eSpritePath[MAX_NAME_LENGTH],
	eSpriteName[MAX_NAME_LENGTH],
	eCacheId
};

enum _: ePlayerData {
	eEnable,
	eSprite,
	eSpriteColor,
	eSpriteLife,
	eSpriteSize,
	eSpriteBrightness
};

new g_sPlayerSprite[MAX_PLAYERS + 1][ePlayerData];

enum _: eCvars {
	eCvarColorRed,
	eCvarColorGreen,
	eCvarColorBlue,
	eCvarLife,
	eCvarSize,
	eCvarBright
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
	eColorDataName[MAX_NAME_LENGTH],
	eColorDataRed,
	eColorDataGreen,
	eColorDataBlue,
};
new g_iDataColors[eColors][eColorData];

enum _: eMenuSpriteData_1 {
	eDefault,
	eLow,
	eMiddle,
	eLong
};
enum _: eMenuSpriteData_2 {
	eLang[eMenuSpriteData_1],
	eValue[eMenuSpriteData_1]
};
enum _: eMenuSpriteData {
	eMenuLife[eMenuSpriteData_2],
	eMenuSize[eMenuSpriteData_2],
	eMenuBright[eMenuSpriteData_2]
};
new g_aMenuSpriteData[eMenuSpriteData];
new g_sLang[eMenuSpriteData*eMenuSpriteData_1][MAX_NAME_LENGTH];

new Array:g_aMenuItems[MAX_PLAYERS + 1];
new g_iMenuPosition[MAX_PLAYERS + 1];
new Array:g_aSprites;

public plugin_precache() {
	register_plugin(PLUGIN, VERSION, AUTHOR);
	new sSpriteData[eSpriteData];
	g_aSprites = ArrayCreate(eSpriteData, 0);

	new sPath[MAX_RESOURCE_PATH_LENGTH];
	get_localinfo("amxx_configsdir", sPath, charsmax(sPath));
	formatex(sPath, charsmax(sPath), "%s/%s", sPath, CUSTOM_SPRITES_DIR);

	if(!dir_exists(sPath))
		mkdir(sPath);

	formatex(sPath, charsmax(sPath), "%s/%s", sPath, CUSTOM_SPRITES_FILE);

	for(new i; i < sizeof(g_iDataSpritesDefault); i++) {
		sSpriteData[eCacheId] = engfunc(EngFunc_PrecacheModel, g_iDataSpritesDefault[i][0]);
		sSpriteData[eSpriteName] = g_iDataSpritesDefault[i][1];
		ArrayPushArray(g_aSprites, sSpriteData);
	}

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
					) == 2) {

					formatex(sSprite, charsmax(sSprite), "sprites/%s/%s.spr", CUSTOM_SPRITES_DIR, sSpritePath);
					if(file_exists(sSprite)) {
						if(sSpriteName[0]) {
							sSpriteData[eCacheId] = precache_model(sSprite);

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
	g_iDataColors[eWhite][eColorDataName] = "PT_MENU_MAIN_COLOR_WHITE";
	g_iDataColors[eWhite][eColorDataRed] = 255;
	g_iDataColors[eWhite][eColorDataGreen] = 255;
	g_iDataColors[eWhite][eColorDataBlue] = 255;

	g_iDataColors[eRed][eColorDataName] = "PT_MENU_MAIN_COLOR_RED";
	g_iDataColors[eRed][eColorDataRed] = 255;
	g_iDataColors[eRed][eColorDataGreen] = 0;
	g_iDataColors[eRed][eColorDataBlue] = 0;

	g_iDataColors[eOrange][eColorDataName] = "PT_MENU_MAIN_COLOR_ORANGE";
	g_iDataColors[eOrange][eColorDataRed] = 255;
	g_iDataColors[eOrange][eColorDataGreen] = 165;
	g_iDataColors[eOrange][eColorDataBlue] = 0;

	g_iDataColors[eYellow][eColorDataName] = "PT_MENU_MAIN_COLOR_YELLOW";
	g_iDataColors[eYellow][eColorDataRed] = 250;
	g_iDataColors[eYellow][eColorDataGreen] = 250;
	g_iDataColors[eYellow][eColorDataBlue] = 55;
	
	g_iDataColors[eGreen][eColorDataName] = "PT_MENU_MAIN_COLOR_GREEN";
	g_iDataColors[eGreen][eColorDataRed] = 0;
	g_iDataColors[eGreen][eColorDataGreen] = 255;
	g_iDataColors[eGreen][eColorDataBlue] = 0;
	
	g_iDataColors[eOceane][eColorDataName] = "PT_MENU_MAIN_COLOR_OCEANE";
	g_iDataColors[eOceane][eColorDataRed] = 79;
	g_iDataColors[eOceane][eColorDataGreen] = 66;
	g_iDataColors[eOceane][eColorDataBlue] = 181;
	
	g_iDataColors[eBlue][eColorDataName] = "PT_MENU_MAIN_COLOR_BLUE";
	g_iDataColors[eBlue][eColorDataRed] = 0;
	g_iDataColors[eBlue][eColorDataGreen] = 0;
	g_iDataColors[eBlue][eColorDataBlue] = 255;
	
	g_iDataColors[ePurple][eColorDataName] = "PT_MENU_MAIN_COLOR_PURPLE";
	g_iDataColors[ePurple][eColorDataRed] = 255;
	g_iDataColors[ePurple][eColorDataGreen] = 0;
	g_iDataColors[ePurple][eColorDataBlue] = 255;
	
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
	g_iCvars[eCvarColorRed] = get_cvar_num("pt_color_red");
	g_iCvars[eCvarColorGreen] = get_cvar_num("pt_color_green");
	g_iCvars[eCvarColorBlue] = get_cvar_num("pt_color_blue");
	g_iCvars[eCvarLife] = get_cvar_num("pt_color_life");
	g_iCvars[eCvarSize] = get_cvar_num("pt_color_size");
	g_iCvars[eCvarBright] = get_cvar_num("pt_color_bright");

	@GetData();
}

@GetData() {
	g_aMenuSpriteData[eMenuLife][eLang][eDefault] = 4*eMenuLife+eDefault;
	g_sLang[4*eMenuLife+eDefault] = "PT_MENU_MAIN_LIFE_DEFAUL";
	g_aMenuSpriteData[eMenuLife][eValue][eDefault] = g_iCvars[eCvarLife];
	
	g_aMenuSpriteData[eMenuLife][eLang][eLow] = 4*eMenuLife+eLow;
	g_sLang[4*eMenuLife+eLow] = "PT_MENU_MAIN_LIFE_SHORT";
	g_aMenuSpriteData[eMenuLife][eValue][eLow] = 10;
	
	g_aMenuSpriteData[eMenuLife][eLang][eMiddle] = 4*eMenuLife+eMiddle;
	g_sLang[4*eMenuLife+eMiddle] = "PT_MENU_MAIN_LIFE_MIDDLE";
	g_aMenuSpriteData[eMenuLife][eValue][eMiddle] = 15;
	
	g_aMenuSpriteData[eMenuLife][eLang][eLong] = 4*eMenuLife+eLong;
	g_sLang[4*eMenuLife+eLong] = "PT_MENU_MAIN_LIFE_LONG";
	g_aMenuSpriteData[eMenuLife][eValue][eLong] = 25;

	g_aMenuSpriteData[eMenuSize][eLang][eDefault] = 4*eMenuSize+eDefault;
	g_sLang[4*eMenuSize+eDefault] = "PT_MENU_MAIN_SIZE_DEFAUL";
	g_aMenuSpriteData[eMenuSize][eValue][eDefault] = g_iCvars[eCvarSize];
	
	g_aMenuSpriteData[eMenuSize][eLang][eLow] = 4*eMenuSize+eLow;
	g_sLang[4*eMenuSize+eLow] = "PT_MENU_MAIN_SIZE_LITTLE";
	g_aMenuSpriteData[eMenuSize][eValue][eLow] = 5;
	
	g_aMenuSpriteData[eMenuSize][eLang][eMiddle] = 4*eMenuSize+eMiddle;
	g_sLang[4*eMenuSize+eMiddle] = "PT_MENU_MAIN_SIZE_MIDDLE";
	g_aMenuSpriteData[eMenuSize][eValue][eMiddle] = 10;
	
	g_aMenuSpriteData[eMenuSize][eLang][eLong] = 4*eMenuSize+eLong;
	g_sLang[4*eMenuSize+eLong] = "PT_MENU_MAIN_SIZE_BIG";
	g_aMenuSpriteData[eMenuSize][eValue][eLong] = 20;
	
	g_aMenuSpriteData[eMenuBright][eLang][eDefault] = 4*eMenuBright+eDefault;
	g_sLang[4*eMenuBright+eDefault] = "PT_MENU_MAIN_BRIGHT_DEFAUL";
	g_aMenuSpriteData[eMenuBright][eValue][eDefault] = g_iCvars[eCvarBright];
	
	g_aMenuSpriteData[eMenuBright][eLang][eLow] = 4*eMenuBright+eLow;
	g_sLang[4*eMenuBright+eLow] = "PT_MENU_MAIN_BRIGHT_LITTLE";
	g_aMenuSpriteData[eMenuBright][eValue][eLow] = 100;
	
	g_aMenuSpriteData[eMenuBright][eLang][eMiddle] = 4*eMenuBright+eMiddle;
	g_sLang[4*eMenuBright+eMiddle] = "PT_MENU_MAIN_BRIGHT_MIDDLE";
	g_aMenuSpriteData[eMenuBright][eValue][eMiddle] = 175;
	
	g_aMenuSpriteData[eMenuBright][eLang][eLong] = 4*eMenuBright+eLong;
	g_sLang[4*eMenuBright+eLong] = "PT_MENU_MAIN_BRIGHT_BIG";
	g_aMenuSpriteData[eMenuBright][eValue][eLong] = 255;
	
}

public client_putinserver(iPlayer) {
	g_sPlayerSprite[iPlayer][eEnable] = false;
	g_sPlayerSprite[iPlayer][eSprite] = 0;
	g_sPlayerSprite[iPlayer][eSpriteColor] = 0;
	g_sPlayerSprite[iPlayer][eSpriteLife] = 0;
	g_sPlayerSprite[iPlayer][eSpriteSize] = 0;
	g_sPlayerSprite[iPlayer][eSpriteBrightness] = 0;
}

public client_disconnected(iPlayer) {
	remove_task(INDEX_POSITION_TASK + iPlayer);
	remove_trail(iPlayer);
}

@Command_Menu(iPlayer) {
	return Show_MainMenu(iPlayer);
}

Show_MainMenu(iPlayer) {
	remove_task(INDEX_POSITION_TASK + iPlayer);
	remove_trail(iPlayer);
	
	SetGlobalTransTarget(iPlayer);

	new aSpriteData[eSpriteData];
	ArrayGetArray(g_aSprites, g_sPlayerSprite[iPlayer][eSprite], aSpriteData);

	new sMenu[MAX_MENU_LENGTH], iKeys = (1<<6|1<<9), 
	iLen = formatex(sMenu, charsmax(sMenu), "\w%l^n^n", "PT_MENU_MAIN_TITLE");
	if(g_sPlayerSprite[iPlayer][eEnable]) {
		set_task(TIME_POSITION_TASK, "check_potision", INDEX_POSITION_TASK + iPlayer, _, _, "b");
		create_trail(iPlayer);
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\r1. \y%l^n", "PT_MENU_MAIN_SPRITES", aSpriteData[eSpriteName]);
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\r2. \y%l^n", "PT_MENU_MAIN_COLOR", g_iDataColors[g_sPlayerSprite[iPlayer][eSpriteColor]][eColorDataName]);
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\r3. \y%l^n", "PT_MENU_MAIN_LIFE", g_sLang[g_aMenuSpriteData[eMenuLife][eLang][g_sPlayerSprite[iPlayer][eSpriteLife]]]);
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\r4. \y%l^n", "PT_MENU_MAIN_SIZE", g_sLang[g_aMenuSpriteData[eMenuSize][eLang][g_sPlayerSprite[iPlayer][eSpriteSize]]]);
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\r5. \y%l^n^n", "PT_MENU_MAIN_BRIGHT", g_sLang[g_aMenuSpriteData[eMenuBright][eLang][g_sPlayerSprite[iPlayer][eSpriteBrightness]]]);
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\r6. \y%l^n^n", "PT_MENU_MAIN_SET_DEFAULT");
		iKeys |= (1<<0|1<<1|1<<2|1<<3|1<<4|1<<5);
	}
	else {
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\d1. \y%l^n", "PT_MENU_MAIN_SPRITES", aSpriteData[eSpriteName]);
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\d2. \y%l^n", "PT_MENU_MAIN_COLOR", g_iDataColors[g_sPlayerSprite[iPlayer][eSpriteColor]][eColorDataName]);
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\d3. \y%l^n", "PT_MENU_MAIN_LIFE", g_sLang[g_aMenuSpriteData[eMenuLife][eLang][g_sPlayerSprite[iPlayer][eSpriteLife]]]);
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\d4. \y%l^n", "PT_MENU_MAIN_SIZE", g_sLang[g_aMenuSpriteData[eMenuSize][eLang][g_sPlayerSprite[iPlayer][eSpriteSize]]]);
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\d5. \y%l^n^n", "PT_MENU_MAIN_BRIGHT", g_sLang[g_aMenuSpriteData[eMenuBright][eLang][g_sPlayerSprite[iPlayer][eSpriteBrightness]]]);
		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\d6. \y%l^n^n", "PT_MENU_MAIN_SET_DEFAULT");
	}
	iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\r7. \y%l^n", g_sPlayerSprite[iPlayer][eEnable] ? 
		"PT_MENU_MAIN_DISABLE" : "PT_MENU_MAIN_ENABLE");

	formatex(sMenu[iLen], charsmax(sMenu) - iLen, "^n\r0. \y%l", "PT_MENU_EXIT");
	return show_menu(iPlayer, iKeys, sMenu, -1, MENU_MAIN_ID);
}

public @Handel_MainMenu(iPlayer, iKey) {
	switch(iKey) {
		case 0: {
			return Show_SpriteMenu(iPlayer, g_iMenuPosition[iPlayer] = 0);
		}
		case 1: {
			if(g_sPlayerSprite[iPlayer][eSpriteColor] + 1 >= eColors) {
				g_sPlayerSprite[iPlayer][eSpriteColor] = 0;
			}
			else {
				g_sPlayerSprite[iPlayer][eSpriteColor]++;
			}
			return Show_MainMenu(iPlayer);
		}
		case 2: {
			if(g_sPlayerSprite[iPlayer][eSpriteLife] + 1 >= eMenuSpriteData_1) {
				g_sPlayerSprite[iPlayer][eSpriteLife] = 1;
			}
			else {
				g_sPlayerSprite[iPlayer][eSpriteLife]++;
			}
			return Show_MainMenu(iPlayer);
		}
		case 3: {
			if(g_sPlayerSprite[iPlayer][eSpriteSize] + 1 >= eMenuSpriteData_1) {
				g_sPlayerSprite[iPlayer][eSpriteSize] = 1;
			}
			else {
				g_sPlayerSprite[iPlayer][eSpriteSize]++;
			}
			return Show_MainMenu(iPlayer);
		}
		case 4: {
			if(g_sPlayerSprite[iPlayer][eSpriteBrightness] + 1 >= eMenuSpriteData_1) {
				g_sPlayerSprite[iPlayer][eSpriteBrightness] = 1;
			}
			else {
				g_sPlayerSprite[iPlayer][eSpriteBrightness]++;
			}
			return Show_MainMenu(iPlayer);
		}
		case 5: {
			@SetDefault(iPlayer);
			return Show_MainMenu(iPlayer);
		}
		case 6: {
			g_sPlayerSprite[iPlayer][eEnable] = !g_sPlayerSprite[iPlayer][eEnable];
			return Show_MainMenu(iPlayer);
		}
	}
	return PLUGIN_HANDLED;
}

Show_SpriteMenu(iPlayer, iPos) {
	if(iPos < 0) {
		return Show_MainMenu(iPlayer);
	}

	ArrayClear(g_aMenuItems[iPlayer]);

	new iSpriteNum = ArraySize(g_aSprites);
	new sSpriteData[eSpriteData];

	for(new i = 0; i < iSpriteNum; i++) {
		ArrayPushCell(g_aMenuItems[iPlayer], i);
	}

	new iItemNum = ArraySize(g_aMenuItems[iPlayer]);
	new bool:bSinglePage = bool:(iItemNum < 10);
	new iItemPerPage = bSinglePage ? 9 : SPRITES_PER_PAGE;
	new i = min(iPos * iItemPerPage, iItemNum);
	new iStart = i - (i % iItemPerPage);
	new iEnd = min(iStart + iItemPerPage, iItemNum);

	g_iMenuPosition[iPlayer] = iStart / iItemPerPage;

	new sMenu[MAX_MENU_LENGTH], iItem, iKeys, iSprite, iLen;

	SetGlobalTransTarget(iPlayer);

	if(bSinglePage) {
		iLen = formatex(sMenu, charsmax(sMenu), "\w%l^n^n", "PT_MENU_SPRITE_TITLE");
	}
	else {
		iLen = formatex(sMenu, charsmax(sMenu), "\w%l \r[%d|%d]^n^n", "PT_MENU_SPRITE_TITLE", g_iMenuPosition[iPlayer]+1, ((iItemNum - 1) / iItemPerPage) + 1);
	}

	for(i = iStart; i < iEnd; i++, iItem++) {
		iSprite = ArrayGetCell(g_aMenuItems[iPlayer], i);
		ArrayGetArray(g_aSprites, iSprite, sSpriteData);

		iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "\r%d. \y%s^n", iItem + 1, sSpriteData[eSpriteName]);
		iKeys |= (1<< iItem);
	}

	if(bSinglePage) {
		for(i = iItem; i < SPRITES_PER_PAGE; i++) {
			iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "^n");
		}

		if(iEnd < iItemNum) {
			iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "^n\r8. %l", "PT_MENU_NEXT");
			iKeys |= (1<<7);
		}
		else if(g_iMenuPosition[iPlayer]) {
			iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "^n\d8. %l", "PT_MENU_NEXT");
		}
	}

	iLen += formatex(sMenu[iLen], charsmax(sMenu) - iLen, "^n\r9. %l", "PT_MENU_BACK");
	formatex(sMenu[iLen], charsmax(sMenu) - iLen, "^n\r0. %l", "PT_MENU_EXIT");
	iKeys |= (1<<8|1<<9);

	return show_menu(iPlayer, iKeys, sMenu, -1, MENU_SPRITES_ID);
}
public @Handel_SpritesMenu(iPlayer, iKey) {
	if(iKey == 9) {
		return PLUGIN_HANDLED;
	}
	switch(iKey) {
		case 7: {
			return Show_SpriteMenu(iPlayer, ++g_iMenuPosition[iPlayer]);
		}
		case 8:{
			return Show_SpriteMenu(iPlayer, --g_iMenuPosition[iPlayer]);
		}
		default: {
			g_sPlayerSprite[iPlayer][eSprite] = ArrayGetCell(g_aMenuItems[iPlayer], g_iMenuPosition[iPlayer] * SPRITES_PER_PAGE + iKey);
			return Show_MainMenu(iPlayer);
		}
	}
	return PLUGIN_HANDLED;
}

public @SetDefault(iPlayer) {
	g_sPlayerSprite[iPlayer][eSpriteColor] = 0;
	g_sPlayerSprite[iPlayer][eSpriteLife] = 0;
	g_sPlayerSprite[iPlayer][eSpriteSize] = 0;
	g_sPlayerSprite[iPlayer][eSpriteBrightness] = 0;
}

public create_trail(iPlayer) {
	if(!is_user_alive(iPlayer) || !g_sPlayerSprite[iPlayer][eEnable]) {
		return false;
	}

	new sSpriteData[eSpriteData];
	ArrayGetArray(g_aSprites, g_sPlayerSprite[iPlayer][eSprite], sSpriteData);

	message_begin(MSG_BROADCAST, SVC_TEMPENTITY);
	write_byte(22);
	write_short(iPlayer); //Player
	write_short(sSpriteData[eCacheId]); //sprite
	write_byte(g_aMenuSpriteData[eMenuLife][eValue][g_sPlayerSprite[iPlayer][eSpriteLife]]); //life
	write_byte(g_aMenuSpriteData[eMenuSize][eValue][g_sPlayerSprite[iPlayer][eSpriteSize]]); //size
	write_byte(g_iDataColors[g_sPlayerSprite[iPlayer][eSpriteColor]][eColorDataRed]); //r
	write_byte(g_iDataColors[g_sPlayerSprite[iPlayer][eSpriteColor]][eColorDataGreen]); //g
	write_byte(g_iDataColors[g_sPlayerSprite[iPlayer][eSpriteColor]][eColorDataBlue]); //b
	write_byte(g_aMenuSpriteData[eMenuBright][eValue][g_sPlayerSprite[iPlayer][eSpriteBrightness]]); //Яркость*/
	message_end();
	
	return true;
}

public check_potision(iPlayer) {
	iPlayer -= INDEX_POSITION_TASK;
	
	static Float:fTime[33], Float:fOrigin[33][3];
	
	if(fTime[iPlayer] + TIME_POSITION_CHECK < get_gametime()) {
		pev(iPlayer, pev_origin, fOrigin[iPlayer]);
		fTime[iPlayer] = get_gametime();
	}
	
	new Float:fOriginTwo[3];
	pev(iPlayer, pev_origin, fOriginTwo);
	
	if(fOrigin[iPlayer][0] == fOriginTwo[0] && fOrigin[iPlayer][1] == fOriginTwo[1] && fOrigin[iPlayer][2] == fOriginTwo[2]) {
		remove_trail(iPlayer);
		create_trail(iPlayer);
	}
}

public remove_trail(iPlayer) {
	message_begin(MSG_BROADCAST, SVC_TEMPENTITY);
	write_byte(99);
	write_short(iPlayer);
	message_end();
}