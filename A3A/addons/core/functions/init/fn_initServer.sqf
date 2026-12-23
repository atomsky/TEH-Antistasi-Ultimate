#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()

//Define and publish logLevel first thing, so we can start logging appropriately.
logLevel = "LogLevel" call BIS_fnc_getParamValue; publicVariable "logLevel"; //Sets a log level for feedback, 1=Errors, 2=Information, 3=DEBUG
A3A_logDebugConsole = "A3A_logDebugConsole" call BIS_fnc_getParamValue; publicVariable "A3A_logDebugConsole";


Info("Server init started");
A3A_serverVersion = QUOTE(VERSION); publicVariable "A3A_serverVersion";
Info_1("Server version: %1",QUOTE(VERSION_FULL));

// ********************** Pre-setup init ****************************************************

if (isClass (missionConfigFile/"CfgFunctions"/"A3A")) exitWith {};          // Pre-mod mission will break. Messaging handled in initPreJIP
if (call A3A_fnc_modBlacklist) exitWith {};

// Init despawn queue very early
GVAR(despawnQueue) = [];

// hide all the HQ objects
{
    _x enableRopeAttach false;
    _x allowDamage false;
    _x hideObjectGlobal true;
} forEach [boxX, flagX, vehicleBox, mapX, petros];

private _wbImage = "Pictures\Mission\whiteboard.paa";
if (!fileExists _wbImage) then { _wbImage = "Pictures\Mission\whiteboard.jpg" };
mapX setObjectTextureGlobal [0, _wbImage];

enableSaving [false,false];

/*
//Disable VN music
if (isClass (configFile/"CfgVehicles"/"vn_module_dynamicradiomusic_disable")) then {
    A3A_VN_MusicModule = (createGroup sideLogic) createUnit ["vn_module_dynamicradiomusic_disable", [worldSize, worldSize,0], [],0,"NONE"];
};
*/

// Shouldn't be anything with dependencies in here
[] call A3A_fnc_initVarCommon;
[] call A3A_fnc_initZones;					// needed here because new-game setup needs to know where the markers are

// Start up the monitor to handle the setup UI
execFSM QPATHTOF(FSMs\initSetupMonitor.fsm);

// ************************ Background init ***********************************************

Info("Background init started");

// U-interface init. May as well do this here, let players set up their groups?
["Initialize"] call BIS_fnc_dynamicGroups;

// No reason not to do this early
[] execVM QPATHTOFOLDER(Scripts\fn_advancedTowingInit.sqf);

// Nav stuff, should have no parameter/save dependence at all
call A3A_fnc_loadNavGrid;
call A3A_fnc_addNodesNearMarkers;		// Needs data from both the above

// JNA preload, does some item type caching, no param dependence
Info("Server JNA preload started");
["Preload"] call jn_fnc_arsenal;

Info("Background init completed");
A3A_backgroundInitDone = true;

Info("Server Initialising PATCOM Variables");
[] call A3A_fnc_patrolInit;

// **************** Starting game, param-dependent init *******************************

// Wait until we have selected/created save data
waitUntil {sleep 0.1; !isNil "A3A_saveData"};

A3A_startupState = "starting"; publicVariable "A3A_startupState";

// Use true params list in case we're loading an autosave from a different version
private _savedParams = A3A_saveData get "params";
[_savedParams, true] call FUNCMAIN(setGameParameters);

// Tell third party mods we're starting up
[CBA_EVENT_SERVER_STARTUP, []] call FUNCMAIN(triggerLocalEvent);

// Might have params dependency at some point
if (A3A_hasACEMedical) then { call A3A_fnc_initACEUnconsciousHandler };

// Need to run this before game load or initial unlocks. Params dependency.
boxX call jn_fnc_arsenal_init;

// This does the actual template loading in the middle somewhere
[A3A_saveData] call A3A_fnc_initVarServer;

// Parameter-dependent vars. Could be moved to initVarServer...
switch (gameMode) do {
    case (2): {
        Occupants setFriend [Invaders,1];
        Invaders setFriend [Occupants,1];
    };
    case (3): { "CSAT_carrier" setMarkerAlpha 0 };
};

if (TEH_VehicleAmmo) then {
    [] spawn {
        while {true} do {
            sleep 1;
            if (missionNamespace getVariable ["HR_GRG_hasAmmoSource", false]) then {
                HR_GRG_hasAmmoSource = false;
                publicVariable "HR_GRG_hasAmmoSource";
            };
        };
    };
};

setTimeMultiplier settingsTimeMultiplier;
Info_1("Time multiplier: %1",timeMultiplier);

// ****************** Load save data or create new *********************************

private _startType = A3A_saveData get "startType";
if (_startType != "new") then
{
    // Setup save info
    private _serverID = A3A_saveData get "serverID";
    private _campaignID = A3A_saveData get "gameID";
    A3A_saveTarget = [_serverID, _campaignID, worldName];
    private _namespace = [profileNamespace, missionProfileNamespace] select (_serverID isEqualTo false);
    A3A_saveDataHM = _namespace getVariable format ["A3A_saveData_%1", _campaignID];

    // * if this hashmap does not exist, we know we're loading an old save not stored as a single hashmap
    // * we generate a new campaign ID for the new save format and store the old one so we can delete old data,
    // * after ensuring existing data is saved to the new format
    if (isNil "A3A_saveDataHM") then {
        private _newID = [] call A3A_fnc_generateSaveID;
        A3A_saveTarget = [_serverID, _newID, worldName, _campaignID];
    };

    Info_1("Loading campaign with ID %1",_campaignID);

    // Do the actual game loading
    call A3A_fnc_loadServer;
	
	//initialize and populate new bullet storage
	if (count jna_dataList < 28) then {
		[] call JN_fnc_arsenal_tehBulletPileMigration;
	};
}
else
{
    // Fill out garrisons, set sides/names as appropriate
    call A3A_fnc_initGarrisons;

    // Do initial arsenal filling
    private _categoriesToPublish = createHashMap;
	
	//Prepare initial rebel equip
	private _equipmentList = FactionGet(reb,"initialRebelEquipment");
    private _startRestriction = TEH_civStart;
    if (pistolStart && {_startRestriction in [0, 2]}) then {
        _startRestriction = 2;
        private _pistolMagazines = [];
        private _longGunMagazines = [];
        {
            _x params ["_class"];
            switch (_class call jn_fnc_arsenal_itemType) do {
                case 0;
                case 1: { _longGunMagazines append compatibleMagazines _class };
                case 2: { _pistolMagazines append compatibleMagazines _class };
            };
        } forEach _equipmentList;
        private _excludedMagazines = _longGunMagazines - _pistolMagazines;
        _equipmentList = _equipmentList select {
            _x params ["_class"];
            !(_class in _excludedMagazines)
        };
    };
	
	if (["Crow_X26"] call A3U_fnc_hasAddon) then {
		_equipmentList pushBack "crow_x26_yellow";
		_equipmentList pushBack "X26_Cartridge";
	};
	
	//Add initial rebel equip to the arsenal
    private _addedClasses = createHashMap;       // dupe proofing
    {
        _x params ["_class", ["_count", -1]];
        if (_class in _addedClasses) then { continue };
        _addedClasses set [_class, nil];

        private _arsenalTab = _class call jn_fnc_arsenal_itemType;
		
		if (_arsenalTab >= _startRestriction && _startRestriction isNotEqualTo 1) then {
			 //0 - all equipment, 1 - no equipment 2 = handguns only, 3 = no weaps
			jna_dataList#_arsenalTab pushBack [_class, _count];         // direct add to avoid O(N^2) issue

			if (_count == -1 || {(minWeaps != -1) && _count >= minWeaps}) then {
				private _categories = _class call A3A_fnc_equipmentClassToCategories;
				{ (missionNamespace getVariable ("unlocked" + _x)) pushBack _class } forEach _categories;
				_categoriesToPublish insert [true, _categories, []];
			};
		};
    } forEach _equipmentList;

    if (TEH_civStart == 1) then {
        A3A_faction_reb set ['uniforms',['U_C_Poor_1']];
    }; //otherwise some factions with extra uniforms will spawn dudes in military gear.
	
	//initialize and populate new bullet storage
	[] call JN_fnc_arsenal_tehBulletPileMigration;
	
    // Publish the unlocked categories (once each)
    { publicVariable ("unlocked" + _x) } forEach keys _categoriesToPublish;

    Info("Initial arsenal unlocks completed");
    call A3A_fnc_checkRadiosUnlocked;

    // HQ placement setup
    private _posHQ = A3A_saveData get "startPos";
    // Disable all nearby roadblocks/specops
    {
        if (markerPos _x distance _posHQ < distanceSPWN) then {
            sidesX setVariable [_x, teamPlayer, true];
        };
    } forEach controlsX;
    petros setPos _posHQ;
    [_posHQ, true] call A3A_fnc_relocateHQObjects;         // sets all the other vars
};

if (_startType != "load") then {
    // Set blank server ID if we don't have one already. They're pretty pointless
    private _serverID = profileNamespace getVariable ["ss_serverID", ""];
    _serverID = [_serverID, false] select (A3A_saveData get "useNewNamespace");

    private _newID = [] call A3A_fnc_generateSaveID;

    Info_1("Creating new campaign with ID %1",_newID);

    A3A_saveTarget = [_serverID, _newID, worldName];
};

// ********************** Post-load init ****************************************************

if (isClass (configFile >> "AntistasiServerMembers")) then
{
    Info("Loading external member list");
    membersX = [];                              // don't use saved (temp) members

    // Load data from the array
    private _memberUIDsFromConfig = getArray (configFile >> "AntistasiServerMembers" >> "MembersArray" >> "uidArray");
    {membersX pushBackUnique _x} forEach _memberUIDsFromConfig;

    // Load data from the classes
    private _memberClasses = "true" configClasses (configFile >> "AntistasiServerMembers" >> "MembersClasses");
    {membersX pushBackUnique (getText (_x >> "uid"))} forEach _memberClasses;
};

// TODO: Do we need this? maybe...
if (isPlayer A3A_setupPlayer) then {
    // Add current admin (setupPlayer) to members list and make them commander
    membersX pushBackUnique getPlayerUID A3A_setupPlayer;
    theBoss = A3A_setupPlayer; publicVariable "theBoss";
};

//add admin as member if not on loggin
addMissionEventHandler ["OnUserAdminStateChanged", {
    params ["_networkId", "_loggedIn", "_votedIn"];

    // userInfo is empty when somebody logs out
    if (!_loggedIn) exitWith {};

    private _userInfo = getUserInfo _networkId;

    if (_userInfo isNotEqualTo []) then {
        private _uid = _userInfo#2;

        if !(_uid in membersX) then {
            membersX pushBack _uid;
            publicVariable "membersX";
        };
    };
}];

publicVariable "membersX";


// Needs params + factions. Might depend on saved data in the future
call A3A_fnc_initSupports;

// Needs saved arsenal data
call A3A_fnc_generateRebelGear;

// Needs A3A_rebelGear for equipping
call A3A_fnc_createPetros;

// Some of these may already be unhidden but we make sure
{ _x hideObjectGlobal false } forEach [boxX, flagX, vehicleBox, mapX, petros];


//HandleDisconnect doesn't get 'owner' param, so we can't use it to handle headless client disconnects.
addMissionEventHandler ["HandleDisconnect",{_this call A3A_fnc_onPlayerDisconnect;false}];
//PlayerDisconnected doesn't get access to the unit, so we shouldn't use it to handle saving.
addMissionEventHandler ["PlayerDisconnected",{
    // Remove player from arsenal in case they disconnected while in it
    private _temp = server getVariable ["jna_playersInArsenal",[]];
    _temp = _temp - [param [4]];
    server setVariable ["jna_playersInArsenal",_temp,true];
    _this call A3A_fnc_onHeadlessClientDisconnect;
    false;
}];

addMissionEventHandler ["BuildingChanged", {
    params ["_oldBuilding", "_newBuilding", "_isRuin"];

    if (_isRuin) then {
        _oldBuilding setVariable ["ruins", _newBuilding];
        _newBuilding setVariable ["building", _oldBuilding];

        // Antenna dead/alive status is handled separately
        if !(_oldBuilding in antennas || {_oldBuilding in antennasDead || {_oldBuilding in A3A_destroyedMilAdministrations}}) then {
            destroyedBuildings pushBack _oldBuilding;
        };
    };
}];

addMissionEventHandler ["EntityKilled", {
    params ["_victim", "_killer", "_instigator"];
    if (typeOf _victim == "") exitWith {};
    private _killerSide = side group ([_instigator, _killer] select (isNull _instigator));
    if (isPlayer _killer) then {
        private _killerUID = getPlayerUID _killer;
        Debug_3("%1 killed by %2. Killer UID: %3",typeOf _victim,_killerSide,_killerUID);
    } else {
        Debug_2("%1 killed by %2",typeOf _victim,_killerSide);
    };

    if !(isNil {_victim getVariable "ownerSide"}) then {
        // Antistasi-created vehicle
        [_victim, _killerSide, false, _killer] call A3A_fnc_vehKilledOrCaptured;
        call FUNCMAIN(postmortem);
    };
	
	if ((_victim isKindOf "Cargo_Tower_base_F") || (_victim isKindOf "Cargo_Patrol_base_F") || (_victim isKindOf "Land_Hlaska")) then {
		private _radius = 10;
		private _ups = 5;
		if (_victim isKindOf "Cargo_Tower_base_F") then { _ups = 20 };

		private _origin = getPosATL _victim;
		_origin set [2, (_origin select 2) + _ups];

		// Kick out gunners
		{
			{
				moveOut _x;
			} forEach crew _x;
			_x setDamage 1;
		} forEach nearestObjects [_origin, ["StaticWeapon"], _radius];

		// Yeet dudes
		{
			private _unit = _x;

			private _pos = getPosATL _unit;

			// Vector from tower to man
			private _vecX = (_pos select 0) - (_origin select 0);
			private _vecY = (_pos select 1) - (_origin select 1);
			private _mag = sqrt (_vecX^2 + _vecY^2);

			if (_mag == 0) then {
				_vecX = 1;
				_vecY = 0;
				_mag = 1;
			};

			// Normalize and scale
			private _pushStrength = 3 + random 2;
			private _dirX = (_vecX / _mag) * _pushStrength;
			private _dirY = (_vecY / _mag) * _pushStrength;

			// Apply
			private _newPos = [
				(_pos select 0) + _dirX,
				(_pos select 1) + _dirY,
				(_pos select 2) + 0.5 + random 1
			];

			_unit setPosATL _newPos;

			if (alive _unit) then {
				_unit setUnconscious true; // Force ragdoll if alive
			};
		} forEach nearestObjects [_origin, ["Man"], _radius];
	};
	
	if ((_victim isKindOf "Air" || _victim isKindOf "StaticWeapon") && (_victim distance2D _killer > 2000) && (_victim getVariable ["ownerSide","Unknown"] in [Occupants, Invaders]) && ((random 100) < 33)) then {
		[(_victim getVariable "ownerSide"), _killer, getPosATL _victim, 0, 1] remoteExec ["A3A_fnc_requestSupport", 2];
	};

    // on killing flyer or armored vehicle, weight of QRF should shift towards Land or Air, whichever is safer.
    // -1 -> 0 weight of Air QRF, many helicopters downed
    // +1 -> 0 weight of Land QRF, many tanks died
    if (_victim isKindOf "Air" && (_victim getVariable ["ownerSide","Unknown"] in [Occupants, Invaders])) then {
        TEH_QRFBalance = -1 max (TEH_QRFBalance - 0.1);
    };
    if (((_victim isKindOf "Tank") || (_victim isKindOf "Wheeled_APC_F")) && (_victim getVariable ["ownerSide","Unknown"] in [Occupants, Invaders])) then {
        TEH_QRFBalance = 1 min (TEH_QRFBalance + 0.1);
    };
	
	if (_victim isKindOf "Air" || (_victim isKindOf "Land" && !(_victim isKindOf "Man"))) then {
		private _box = boundingBoxReal _victim;
		private _size = (_box#1) vectorDiff (_box#0);  // [width, length, height]
		private _range = (sqrt ((_size#0)^2 + (_size#1)^2)) / 2 + 1;  // Diagonal radius + buffer
		[_victim, [
			localize "STR_TEH_ACTION_REMOVE_WRECK",                             // Action title
			{
				params ["_target", "_caller"];
                if ([getPosATL player] call A3A_fnc_enemyNearCheck) exitWith {
	                [localize "STR_TEH_WRECK_REMOVAL_FAILED", localize "STR_TEH_WRECK_REMOVAL_ENEMIES_NEARBY"] call SCRT_fnc_misc_deniedHint;
                };
				[_caller,_target] spawn A3A_fnc_sellVehicle;
			},
			nil,                                        // Arguments
			4,                                          // Priority
			false,                                      // ShowWindow
			true,                                       // HideOnUse
			"",                                         // Shortcut
			"(isPlayer _this) && (_this == vehicle _this)",  // on foot, player only
			_range                                     // Distance to appear
		]] remoteExec ["addAction", 0, _victim];
	};
}];

serverInitDone = true; publicVariable "serverInitDone";
Info("Setting serverInitDone as true");
A3A_startupState = "completed"; publicVariable "A3A_startupState";

// Because CBA events are blocking, we can't have third party stuff block us 
// from executing the stuff below. So we spawn it.
[CBA_EVENT_SERVER_INIT_DONE, []] spawn FUNCMAIN(triggerLocalEvent);

// ********************* Initialize loops *******************************************

[] spawn A3A_fnc_distance;                          // Marker spawn loop
[] spawn A3A_fnc_resourcecheck;                     // 10-minute loop
[] spawn A3A_fnc_aggressionUpdateLoop;              // 1-minute loop
[] spawn A3A_fnc_garbageCleanerTracker;             // 5-minute loop
[] spawn A3A_fnc_despawnQueueProcessor;
[] spawn SCRT_fnc_rivals_activityUpdateLoop;
[] spawn SCRT_fnc_rivals_eventLoop;
if (areRandomEventsEnabled) then {
    [] spawn SCRT_fnc_encounter_gameEventLoop;
};

savingServer = false;           // enable saving

// Autosave loop. Save if there were any players on the server since the last save.
[] spawn {
    private _lastPlayerCount = count (call A3A_fnc_playableUnits);
    while {true} do
    {
        autoSaveTime = time + autoSaveInterval;
        waitUntil { sleep 60; time > autoSaveTime; };
        private _playerCount = count (call A3A_fnc_playableUnits);
        if (autoSave && (_playerCount > 0 || _lastPlayerCount > 0)) then {
            [] remoteExecCall ["A3A_fnc_saveLoop", 2];
        };
        _lastPlayerCount = _playerCount;
    };
};

[] spawn A3A_fnc_spawnDebuggingLoop;

//Enable performance logging
[] spawn {
    private _logPeriod = [30, 10] select (logLevel == 3);
    while {true} do
    {
        //Sleep if no player is online
        if ((allPlayers - (entities "HeadlessClient_F")) isEqualTo []) then
        {
            waitUntil {sleep 10; ((allPlayers - (entities "HeadlessClient_F")) isNotEqualTo [])};
        };

        [] call A3A_fnc_logPerformance;
        sleep _logPeriod;
    };
};

if (!TEH_enableLambs && (isClass (configFile >> "CBA_Extended_EventHandlers")) && (
    isClass (configFile >> "CfgPatches" >> "lambs_danger"))) then {
    // disable lambs danger fsm entrypoint
    ["CAManBase", "InitPost", {
        params ["_unit"];
        (group _unit) setVariable ["lambs_danger_disableGroupAI", true];
        _unit setVariable ["lambs_danger_disableAI", true];
    }] call CBA_fnc_addClassEventHandler;
};



if(A3A_hasZen) then 
{
    ["zen_common_createZeus", {
        [_this] spawn {
            params ["_unit"];

            // wait in case our event was called first
            waitUntil {sleep 1; !isNull getAssignedCuratorLogic _unit};

            //now add the logging to the module
            [[getAssignedCuratorLogic _unit]] remoteExecCall ["A3A_fnc_initZeusLogging",0];
            [[getAssignedCuratorLogic _unit]] remoteExecCall ["SCRT_fnc_build_initZeusPersistence", 0, true];
        };
    }] call CBA_fnc_addEventHandler;
};

if(A3A_hasACE) then 
{
    ["ace_zeus_createZeus", {
        [_this] spawn {
            params ["_unit"];

            // wait in case our event was called first
            waitUntil {sleep 1; !isNull getAssignedCuratorLogic _unit};

            //now add the logging to the module
            [[getAssignedCuratorLogic _unit]] remoteExecCall ["A3A_fnc_initZeusLogging",0];
            [[getAssignedCuratorLogic _unit]] remoteExecCall ["SCRT_fnc_build_initZeusPersistence", 0, true];
        };
    }] call CBA_fnc_addEventHandler;
};

call A3U_fnc_initZones;

if (enableSpectrumDevice) then {
    [] execVM QPATHTOFOLDER(Scripts\SpectumDevice\spectrum_device.sqf);
    [] execVM QPATHTOFOLDER(Scripts\SpectumDevice\sa_ewar.sqf);
};

Info("initServer completed");
