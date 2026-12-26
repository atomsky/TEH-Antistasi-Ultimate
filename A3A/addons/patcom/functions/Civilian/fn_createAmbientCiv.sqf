/*
    Author: [Hazey]
    Description:
        Create Ambient Civ's within city

    Arguments:
        <String> City Marker where you would like the Ambient Civilians created.
        Note, the marker must be provided from citiesX

    Return Value:
        N/A

    Scope: Any
    Environment: Any
    Public: No

    Example: 
        [[_marker], "A3A_fnc_createAmbientCiv"] call A3A_fnc_scheduler;

    License: MIT License
*/

#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()
params ["_markerX"];

// We only want to run on the server and not on the players
if (!isServer and hasInterface) exitWith {};

if (_markerX in destroyedSites) exitWith {};

private _lowCiv = Faction(civilian) getOrDefault ["attributeLowCiv", false];
private _civNonHuman = Faction(civilian) getOrDefault ["attributeCivNonHuman", false];

if (_lowCiv) exitWith {};
if ("seaport" in _markerX && {_civNonHuman}) exitWith {};

private _sideX = sidesX getVariable [_markerX,sideUnknown];
private _faction = Faction(_sideX);

private _groupSide = civilian;

private _spawnKey = _markerX + "_civ";
private _civilianGroups = [];
private _soundSources = [];
private _lightSources = [];
private _civilians = [];
private _special = [];
private _buildings = [];
private _positionX = getMarkerPos (_markerX);
private _locationRadius = [_markerX] call A3A_fnc_sizeMarker;
private _dayState = [] call A3A_fnc_getDayState;

_buildings = nearestObjects [_positionX, ["House"], _locationRadius];

Info_2("Spawning City Civilians in %1 with a radius of %2",_markerX,_locationRadius);

private _cityData = A3A_townData getOrDefault [_markerX, []];
if (_cityData isEqualTo []) exitWith {
    Error_1("No town data found for marker %1",_markerX);
};
private _numCiv = round (1.5 * sqrt (_cityData # 0) * (1 - tierWar / 20));

// We don't want to add too many civ's.
if (_numCiv > maxCiviliansPerTown) then {
    _numCiv = maxCiviliansPerTown;
};

if (_faction isEqualTo A3A_faction_reb && {_civNonHuman}) exitWith {
    if (count units civilian >= globalCivilianMax) exitWith {
        Info("Global Civilian spawn limit reached! - Exiting");
    };

    for "_i" from 1 to _numCiv do {
        private _groupX = createGroup _groupSide;
        private _spawnPosition = [_positionX, 10, 150, 3, 0, -1, 0] call A3A_fnc_getSafePos;
        private _civUnit = [_groupX, FactionGet(civ,"unitMan"), _spawnPosition, [],0, "NONE"] call A3A_fnc_createUnit;
        _civUnit setPosATL _spawnPosition;
        _civilianGroups pushBack _groupX;
        _civilians pushBack _civUnit;
        [_civUnit] spawn A3A_fnc_civilianInitEH;
        [_groupX] call A3A_fnc_patrolLoop;
    };

    // need to repaste this so civs actually get removed
    waitUntil {sleep 1;(spawner getVariable _spawnKey == 2)};
    {if (alive _x) then {deleteVehicle _x};} forEach _civilians;
    { deleteGroup _x } forEach _civilianGroups;
    {deleteVehicle _x} forEach _soundSources;
    {deleteVehicle _x} forEach _lightSources;
}; // we don't want enemies spawning in friendly cities, call them "safe havens"

// Disregard the above statement if civs aren't human
if (_civNonHuman) exitWith
{
    if (count _special >= (globalCivilianMax * 2) && {zombiesUncapped isEqualTo false}) exitWith {
        Info("Global spawn limit reached! - Exiting");
    };

    // if (_numCiv < 5) then {_numCiv = _numCiv * 2}; // we want the cities to be infested, no?
    if (maxCiviliansPerTown <= 10) then {
        _numCiv = random [6, 8, 10];
    };

    if (zombiesUncapped isEqualTo true) then {
        _numCiv = _numCiv * (selectRandom [2,3]);
    };
    
    switch _faction do
    {
        case A3A_faction_occ : 
        {
            _groupSide = east; // if city is occupant, make the zombies invader
        };
        case A3A_faction_inv : 
        {
            _groupSide = west; // if city is invader, make the zombies occupant
        };
    };

    for "_i" from 1 to _numCiv do {
        private _groupX = createGroup _groupSide;
        private _spawnPosition = [_positionX, 10, 30, 3, 0, -1, 0] call A3A_fnc_getSafePos;

        private _civUnit = [_groupX, FactionGet(civ,"unitSpecial"), _spawnPosition, [],0, "NONE"] call A3A_fnc_createUnit;

        _civUnit setPosATL _spawnPosition;
        _civilianGroups pushBack _groupX;
        _special pushBack _civUnit;
        [_civUnit] spawn A3A_fnc_civilianInitEH;
        [_groupX] call A3A_fnc_patrolLoop;
    };

    // need to repaste this so civs actually get removed
    waitUntil {sleep 1;(spawner getVariable _spawnKey == 2)};
    {if (alive _x) then {deleteVehicle _x};} forEach _civilians;
    {if (alive _x) then {deleteVehicle _x};} forEach _special;
    { deleteGroup _x } forEach _civilianGroups;
    {deleteVehicle _x} forEach _soundSources;
    {deleteVehicle _x} forEach _lightSources;
}; // This ensures the zombies are always aggro to the city owner

// Human population and named NPCs have separate spawn lists.
private _initTownDialog = {
    params ["_unit"];
    _unit setVariable ["TEH_Town", _markerX, true];
    _unit setVariable ["TEH_noIntel", _sideX == teamPlayer, true];
    _unit setVariable ["TEH_RebelLoyalty", random 100 > (_cityData # 2), true];
};

private _takeHousePosition = {
    if (_buildings isEqualTo []) exitWith {[objNull, []]};
    private _house = _buildings deleteAt (floor random count _buildings);
    private _positions = [_house] call BIS_fnc_buildingPositions;
    if (_positions isEqualTo []) exitWith {[objNull, []]};
    [_house, selectRandom _positions]
};

// Ordinary civilians use the population budget. Role NPCs have their own spawn rules.
for "_i" from 1 to _numCiv do {
    if (({isNil {_x getVariable "TEH_CivRole"}} count units civilian) >= globalCivilianMax) exitWith {
        Info("Global Civilian spawn limit reached! - Exiting");
    };

    (call _takeHousePosition) params ["_building", "_spawnPosition"];
    private _spawnInBuilding = !isNull _building;
    if (!_spawnInBuilding) then {
        _spawnPosition = [_positionX, 10, 150, 3, 0, -1, 0] call A3A_fnc_getSafePos;
    };

    private _groupX = createGroup _groupSide;
    if (isNull _groupX) exitWith {};
    private _civUnit = [_groupX, FactionGet(civ,"unitMan"), _spawnPosition, [], 0, "NONE"] call A3A_fnc_createUnit;
    if (isNull _civUnit) exitWith {deleteGroup _groupX};

    _civUnit setPosATL _spawnPosition;
    _civilianGroups pushBack _groupX;
    _civilians pushBack _civUnit;

    [_civUnit] call _initTownDialog;
    [_civUnit] spawn A3A_fnc_civilianInitEH;

    if (_spawnInBuilding) then {
        if (_dayState == "EVENING" || {_dayState == "NIGHT"}) then {
            private _light = [_building] call A3A_fnc_createRoomLight;
            _lightSources pushBack _light;
        };

        if (_dayState == "MORNING") then {
            if (4 > random 10) then {
                private _soundSource = [_building] call A3A_fnc_createMusicSource;
                _soundSources pushBack _soundSource;
            };

            private _light = [_building] call A3A_fnc_createRoomLight;
            _lightSources pushBack _light;
        };

        if (_dayState == "DAY") then {
            if (7 > random 10) then {
                private _soundSource = [_building] call A3A_fnc_createMusicSource;
                _soundSources pushBack _soundSource;
            };

            [_groupX] call A3A_fnc_patrolLoop;
        };
    } else {
        [_groupX] call A3A_fnc_patrolLoop;
    };
};

// Role units get independent positions and groups, and share the town cleanup.
private _spawnRoleUnit = {
    params ["_type"];

    private _group = createGroup _groupSide;
    if (isNull _group) exitWith {objNull};
    private _position = [_positionX, 10, 150, 3, 0, -1, 0] call A3A_fnc_getSafePos;
    private _unit = [_group, _type, _position, [], 0, "NONE"] call A3A_fnc_createUnit;
    if (isNull _unit) exitWith {
        deleteGroup _group;
        objNull
    };

    _unit setPosATL _position;
    _civilianGroups pushBack _group;
    _special pushBack _unit;
    _unit
};

if (random 100 < (aggressionOccupants + aggressionInvaders)) then {
    private _press = [FactionGet(civ,"unitPress")] call _spawnRoleUnit;
    if (!isNull _press) then { [_press] call A3A_fnc_setupPress };
};

private _mechanicsCar = objNull;
if (random 100 < 66 && {civVehiclesWeighted isNotEqualTo []}) then {
    private _mechanic = ["C_Man_UtilityWorker_01_F"] call _spawnRoleUnit;
    if (!isNull _mechanic) then {
        private _carPos = [getPosATL _mechanic, 2, 6, 3, 0, -1, 0] call A3A_fnc_getSafePos;
        private _carType = selectRandomWeighted civVehiclesWeighted;
        _mechanicsCar = createVehicle [_carType, _carPos, [], 0, "NONE"];

        if (isNull _mechanicsCar) then {
            deleteVehicle _mechanic;
        } else {
            _mechanicsCar setDir random 360;
            _mechanicsCar setVectorUp surfaceNormal getPosATL _mechanicsCar;
            [_mechanic, _mechanicsCar] call A3A_fnc_setupMechanic;
        };
    };
};

private _townStatesKey = "TEH_CivDialogTownStates";
private _townStates = missionNamespace getVariable [_townStatesKey, createHashMap];
private _townState = _townStates getOrDefault [_markerX, createHashMap];
private _joe = objNull;
private _bob = objNull;
private _rick = objNull;

if (({alive _x} count _civilians) >= 5 && {!(_townState getOrDefault ["CacheCompleted", false])}) then {
    _joe = [FactionGet(civ,"unitMan")] call _spawnRoleUnit;
    if (!isNull _joe) then {
        _bob = [FactionGet(civ,"unitMan")] call _spawnRoleUnit;
        if (isNull _bob) then { deleteVehicle _joe };
    };
};

if (maxCiviliansPerTown > 0 && {globalCivilianMax > 0}) then {
    _rick = [FactionGet(civ,"unitMan")] call _spawnRoleUnit;
};

if (!isNull _joe || {!isNull _rick}) then {
    // Read the latest state after spawning. Keep quest progress set by dialog actions.
    _townStates = missionNamespace getVariable [_townStatesKey, createHashMap];
    _townState = _townStates getOrDefault [_markerX, createHashMap];
    _townState set ["Town", _markerX];

    if (!isNull _joe) then {
        if (_townState getOrDefault ["CacheCompleted", false]) then {
            deleteVehicle _joe;
            deleteVehicle _bob;
        } else {
            [_joe] call A3A_fnc_setupJoe;
            [_bob] call A3A_fnc_setupBob;
            _townState set ["CacheStarted", true];
            _townState set ["CacheLead", _joe];
            _townState set ["CacheContact", _bob];
        };
    };
    if (!isNull _rick) then {
        _townState set ["PetrosContact", _rick];
    };

    _townStates set [_markerX, _townState];
    missionNamespace setVariable [_townStatesKey, _townStates, true];
};

{
    if (!isNull _x) then {
        [_x] call _initTownDialog;
        if (_x isEqualTo _rick) then { [_x] call A3A_fnc_setupRick };
        [_x] spawn A3A_fnc_civilianInitEH;
        [_x] call A3A_fnc_dialogCivAction;
        [group _x] call A3A_fnc_patrolLoop;
    };
} forEach [_joe, _bob, _rick];

// Roll once per town activation. Failure to allocate the gang must not skip cleanup.
private _hasGopniks = false;
if (random 100 < 66) then {
    private _group = createGroup east;
    if (!isNull _group) then {
        _civilianGroups pushBack _group;
        private _position = (call _takeHousePosition) # 1;
        if (_position isEqualTo []) then {
            _position = [_positionX, 10, 150, 3, 0, -1, 0] call A3A_fnc_getSafePos;
        };

        private _count = 3 + floor random 3;
        for "_i" from 1 to _count do {
            private _unit = _group createUnit ["O_Spotter_F", _position, [], 3, "NONE"];
            if (!isNull _unit) then {
                _special pushBack _unit;
                _hasGopniks = true;
                [_unit] call A3A_fnc_setupGopnik;
            };
        };
    };
};

// Keep the original rolls, falling back to no lead when its NPCs did not spawn.
private _hasCacheContacts = alive _joe && {alive _bob};
{
    private _hint = selectRandomWeighted ["none",0.2,"rick",0.4,"bob",0.15,"bandits",0.25];
    if ((_hint == "bandits" && {!_hasGopniks}) || {_hint == "bob" && {!_hasCacheContacts}} || {_hint == "rick" && {!alive _rick}}) then {
        _hint = "none";
    };
    _x setVariable ["TEH_ArmsInfo", _hint, true];
    [_x] call A3A_fnc_dialogCivAction;
} forEach _civilians;

// Clear this activation's quest references without resetting cache completion.
waitUntil {sleep 1; spawner getVariable [_spawnKey, 2] == 2};
_townStates = missionNamespace getVariable [_townStatesKey, createHashMap];
_townState = _townStates getOrDefault [_markerX, createHashMap];
private _stateChanged = false;
{
    _x params ["_key", "_unit"];
    if (!isNull _unit && {_unit isEqualTo (_townState getOrDefault [_key, objNull])}) then {
        _townState deleteAt _key;
        _stateChanged = true;
    };
} forEach [["CacheLead", _joe], ["CacheContact", _bob], ["PetrosContact", _rick]];
if (_stateChanged) then {
    _townStates set [_markerX, _townState];
    missionNamespace setVariable [_townStatesKey, _townStates, true];
};

{if (alive _x) then {deleteVehicle _x};} forEach _civilians;
{if (alive _x) then {deleteVehicle _x};} forEach _special;
{deleteGroup _x} forEach _civilianGroups;
{deleteVehicle _x} forEach _soundSources;
{deleteVehicle _x} forEach _lightSources;
if (!isNull _mechanicsCar) then {deleteVehicle _mechanicsCar};
