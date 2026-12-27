/*
Author: Barbolani, Bob-Murphy, Wurzel0701, Triada, TEH Megamin

Description:
    Handles the spawned state of locations, scheduling spawning,
    handling simulation state of garrisons, and marking for de-spawning
    (de-spawning handled in the spawning code).

Arguments: <nil>
Return Value: <nil>
Scope: Server
Environment: Scheduled
Public: No
Dependencies:
    Occupants, Invaders, teamPlayer, markersX, forcedSpawn, spawner,
    controlsX, airportsX, milbases, resourcesX, factories, outposts, seports,
    A3A_fnc_createAICities, A3A_fnc_createAIcontrols,
    A3A_fnc_createAIAirplane, A3A_fnc_createAIresources, A3A_fnc_createAIOutposts,
    A3A_fnc_createSDKGarrisons

Example: [] spawn A3A_fnc_distance;
*/

/* -------------------------------------------------------------------------- */
/*                                   defines                                  */
/* -------------------------------------------------------------------------- */

// the spawn units array will update ones at this count cycles
/* -------------------------------------------------------------------------- */
/*                                   defines                                  */
/* -------------------------------------------------------------------------- */

#define ENABLED 0
#define DISABLED 1
#define DESPAWN 2

private _teamplayer = [];
private _occupants = [];
private _invaders = [];
private _players = [];
private _playerVehicles = [];
private _scavenging = createHashMap;

/* -------------------------------------------------------------------------- */
/*                             unified marker processor                       */
/* -------------------------------------------------------------------------- */

private _processMarker = {
    params ["_marker","_forceAnchor"];

    // resolve marker side
    private _side = sidesX getVariable [_marker, sideUnknown];
    private _previous = TEH_locationSpawns getOrDefault [_marker, []];
    if (_previous isNotEqualTo [] && {_previous#1 == "skipped"}) then {
        _previous set [1, "done"];
        spawner setVariable [_marker, DESPAWN, true];
    };
	// resolve marker state
	private _state = spawner getVariable [_marker, DESPAWN];
    private _anchored = _forceAnchor;
    private _isCity = _marker in citiesX;
    private _spawnKey = _marker + "_civ";
    private _civState = if (_isCity) then {spawner getVariable [_spawnKey, DESPAWN]} else {DESPAWN};
    private _wasDespawned = _state == DESPAWN && {_civState == DESPAWN};
       
    /* ---------------------- city civ (timer) handling ---------------------- */
    // This preserves the original _processCityCivMarker behaviour, using nearestObjects
    if (_isCity) then {
        private _timeKey  = _spawnKey + "_time";

        // Check for any (live) player or a player corpse (originalside == teamPlayer)

        switch (_civState) do {
            case ENABLED: {
                if (_anchored) exitWith { spawner setVariable [_timeKey, time + 30, false]; };
                if (spawner getVariable _timeKey > time) exitWith {};
                _civState = DESPAWN;
                spawner setVariable [_spawnKey, _civState, true];
            };
            case DESPAWN: {
                if (!_anchored) exitWith {};
                _civState = ENABLED;
                spawner setVariable [_spawnKey, _civState, true];
                spawner setVariable [_timeKey, time + 30, false];

                if !(_marker in destroyedSites) then {
                    // from _processCityCivMarker
                    [[_marker], "A3A_fnc_createAmbientCiv"] call A3A_fnc_scheduler;
                    [[_marker], "A3A_fnc_createAmbientCivTraffic"] call A3A_fnc_scheduler;
                    [[_marker], "SCRT_fnc_rivals_trySpawnWanderingGroup"] call A3A_fnc_scheduler;
                };
            };
        };
    };

    if (_anchored == false) then {
        /* ---------------------- compute hostile sides for this marker ---------------------- */
        private _hostileSides = [[],[]];
        switch (_side) do {
            case Occupants:    { _hostileSides = [_teamplayer, _invaders]; };   // Occupant markers consider players + invaders hostile
            case Invaders:     { _hostileSides = [_teamplayer, _occupants]; };  // Invader markers consider players + occupants hostile
            case teamPlayer:   { _hostileSides = [_occupants, _invaders]; };    // Player markers consider both NPC factions hostile
        };

        private _range = distanceSPWN;
        private _aaAircraftNearby = false;
        if (_marker in aapostsFIA) then {
            private _aircraftRange = distanceSPWN * PCF_AAPostSpawnDistance;
            _aaAircraftNearby = (allUnits inAreaArray [_marker, _aircraftRange, _aircraftRange]) findIf {
                vehicle _x isKindOf "Air" && {side group _x in [Occupants, Invaders]}
            } != -1;
            if (_aaAircraftNearby) then { _range = _aircraftRange };
        };
        _anchored = ( _hostileSides#0 inAreaArray [_marker, _range,_range] isNotEqualTo [] )
                 || ( _hostileSides#1 inAreaArray [_marker, _range,_range] isNotEqualTo [] )
                 || _aaAircraftNearby
                 || ( _marker in forcedSpawn );
    };

    /* ---------------------- state machine (ENABLED / DISABLED / DESPAWN) ---------------------- */

    switch (_state) do {
        case ENABLED: {
            // if any hostile or marker forced to spawn -> keep enabled
            if (_anchored) exitWith {};
            // otherwise disable
            _state = DISABLED;
            spawner setVariable [_marker, _state, true];
        };

        case DISABLED: {
            // presence of hostile or forced spawn -> enable
            if (_anchored) then {
                _state = ENABLED;
                spawner setVariable [_marker, _state, true];
            } else {
                // no hostiles -> move to DESPAWN state
                _state = DESPAWN;
                spawner setVariable [_marker, _state, true];
            };
        };

        case DESPAWN: {
            // remain despawned unless hostile present or forced spawn
            if (!_anchored) exitWith {};
            if (_previous isNotEqualTo [] && {(_previous#1 != "done") || {count (_previous#2) > 0}}) exitWith {};
            private _function = if (_side == teamPlayer) then {
                switch (true) do {
                    case (_marker in watchpostsFIA): { "SCRT_fnc_outpost_createWatchpostDistance" };
                    case (_marker in roadblocksFIA): { "SCRT_fnc_outpost_createRoadblockDistance" };
                    case (_marker in aapostsFIA): { "SCRT_fnc_outpost_createAaDistance" };
                    case (_marker in atpostsFIA): { "SCRT_fnc_outpost_createAtDistance" };
                    case (_marker in hmgpostsFIA): { "SCRT_fnc_outpost_createHmgDistance" };
                    case (!(_marker in controlsX)): { "A3A_fnc_createSDKGarrisons" };
                    default { "" };
                };
            } else {
                switch (true) do {
                    case (_marker in citiesX): { "A3A_fnc_createAICities" };
                    case (_marker in controlsX): { "A3A_fnc_createAIcontrols" };
                    case (_marker in airportsX): { "A3A_fnc_createAIAirplane" };
                    case (_marker in resourcesX);
                    case (_marker in factories): { "A3A_fnc_createAIresources" };
                    case (_marker in outposts);
                    case (_marker in seaports): { "A3A_fnc_createAIOutposts" };
                    case (_marker in milbases): { "A3A_fnc_createAIMilbase" };
                    case (_marker in milAdministrationsX && {_side == Occupants}): { "A3A_fnc_createAIMilAdmin" };
                    default { "" };
                };
            };
            private _managed = _function in [
                "A3A_fnc_createAIAirplane", "A3A_fnc_createAIresources", "A3A_fnc_createAIOutposts",
                "A3A_fnc_createAIMilbase", "A3A_fnc_createAIMilAdmin"
            ] || {_function == "A3A_fnc_createSDKGarrisons" && {
                _marker in airportsX || {_marker in milbases} || {_marker in outposts} || {_marker in seaports}
                || {_marker in resourcesX} || {_marker in factories} || {_marker in milAdministrationsX}
            }};
            private _location = [];
            isNil {
                if (sidesX getVariable [_marker, sideUnknown] != _side) exitWith {};
                if (_managed) then {
                    private _generation = (spawner getVariable [_marker + "_TEH_spawnId", 0]) + 1;
                    private _revision = spawner getVariable [_marker + "_TEH_ownerRevision", 0];
                    TEH_locationSpawns set [_marker, [_generation, "queued", createHashMap, 2]];
                    spawner setVariable [_marker + "_TEH_spawnId", _generation, true];
                    _location = [_generation, _side, _revision];
                };
                _state = ENABLED;
                spawner setVariable [_marker, _state, true];
            };
            if (_state == ENABLED && {_function != ""}) then {
                [[_marker], _function, _location] call A3A_fnc_scheduler;
            };
        };
    };

    // Both the garrison and civilian population must be gone before scavenging a town.
    private _isDespawned = _state == DESPAWN && {_civState == DESPAWN};
    if (_isDespawned == _wasDespawned) exitWith {};
    if (_isDespawned) exitWith {
        if (_marker != "Synd_HQ" && {!isNil "loot_vehicle_fnc_scavengeLocation"}) then {
            _scavenging set [_marker, [_marker] spawn loot_vehicle_fnc_scavengeLocation];
        };
    };

    private _worker = _scavenging deleteAt _marker;
    if (!isNil "_worker" && {!scriptDone _worker}) then { terminate _worker };
};

private _checkNearbyPlayers = {
    params ["_mrkr"];
    _players inAreaArray [_mrkr,distanceSPWN,distanceSPWN] isNotEqualTo [];
};

/* -------------------------------------------------------------------------- */
/*                                     start                                  */
/* -------------------------------------------------------------------------- */

if !(isServer) exitWith {};

// Server-only state: marker -> [generation, primary worker state, attached workers, primary owner].
TEH_locationSpawns = createHashMap;
TEH_nextLocationWorker = 0;

["TEH_locationPrimary", {
    params ["_marker", "_generation", "_status", ["_side", sideUnknown], ["_revision", -1]];
    private _cycle = TEH_locationSpawns getOrDefault [_marker, []];
    if (_cycle isEqualTo [] || {_cycle#0 != _generation}) exitWith {};
    if (_status == "claim" && {_cycle#1 == "queued"}) exitWith {
        private _accepted = spawner getVariable [_marker, DESPAWN] != DESPAWN
            && {sidesX getVariable [_marker, sideUnknown] == _side}
            && {spawner getVariable [_marker + "_TEH_ownerRevision", 0] == _revision};
        _cycle set [1, ["skipped", "running"] select _accepted];
        spawner setVariable [_marker + "_TEH_spawnGrant", [_generation, _accepted], true];
    };
    if (_cycle#1 != "running") exitWith {};
    if (_status == "skipped") exitWith { _cycle set [1, "skipped"] };
    if (_status == "done") then { _cycle set [1, "done"] };
}] call CBA_fnc_addEventHandler;

["TEH_locationWorkerRegister", {
    params ["_marker", "_generation", "_side", "_revision", "_group", "_ticket"];
    if (isNull _group) exitWith {};
    private _cycle = TEH_locationSpawns getOrDefault [_marker, []];
    private _accepted = _cycle isNotEqualTo [] && {_cycle#0 == _generation} && {spawner getVariable [_marker, DESPAWN] != DESPAWN}
        && {_cycle#1 == "running"} && {sidesX getVariable [_marker, sideUnknown] == _side}
        && {spawner getVariable [_marker + "_TEH_ownerRevision", 0] == _revision};
    if (_accepted) then {
        (_cycle#2) set [_ticket, [groupOwner _group, _group, units _group, _side, _revision]];
    };
    _group setVariable ["TEH_locationWorkerTicket", [_ticket, _accepted], true];
}] call CBA_fnc_addEventHandler;

["TEH_locationWorkerDone", {
    params ["_marker", "_generation", "_ticket"];
    private _cycle = TEH_locationSpawns getOrDefault [_marker, []];
    if (_cycle isEqualTo [] || {_cycle#0 != _generation}) exitWith {};
    (_cycle#2) deleteAt _ticket;
}] call CBA_fnc_addEventHandler;

addMissionEventHandler ["PlayerDisconnected", {
    private _owner = param [4];
    {
        private _marker = _x;
        _y params ["_generation", "_status", "_workers", "_primaryOwner"];
        if (_owner == _primaryOwner) then {
            if (_status == "queued") then {
                _y set [1, "skipped"];
            };
            if (_status == "running") then {
                diag_log format ["TEH: location %1 spawn %2 lost its HC before cleanup", _marker, _generation];
            };
        };
        {
            if (_y isEqualTo [] || {_y#0 != _owner}) then { continue };
            [_marker, _generation, _x, _y] spawn {
                params ["_marker", "_generation", "_ticket", "_entry"];
                _entry params ["", "_group", "_units", "_side", "_revision"];
                waitUntil {sleep 5; spawner getVariable [_marker, DESPAWN] == DESPAWN};
                private _cycle = TEH_locationSpawns getOrDefault [_marker, []];
                if (_cycle isEqualTo [] || {_cycle#0 != _generation} || {!(_ticket in (_cycle#2))}) exitWith {};
                private _sameOwner = sidesX getVariable [_marker, sideUnknown] == _side
                    && {spawner getVariable [_marker + "_TEH_ownerRevision", 0] == _revision};
                {
                    if (!alive _x || {_x getVariable ["markerX", ""] != _marker}) then { continue };
                    private _attached = group _x == _group && {!isPlayer _x} && {isNull objectParent _x} && {_x call A3A_fnc_canFight};
                    if (_sameOwner && {_attached}) then {
                        deleteVehicle _x;
                    } else {
                        _x setVariable ["markerX", nil, true];
                        if (_sameOwner) then { [_x getVariable "unitType", _side, _marker, -1] call A3A_fnc_garrisonUpdate };
                    };
                } forEach _units;
                if (!isNull _group && {local _group}) then { _group deleteGroupWhenEmpty true };
                ["TEH_locationWorkerDone", [_marker, _generation, _ticket]] call CBA_fnc_serverEvent;
            };
        } forEach _workers;
    } forEach TEH_locationSpawns;
}];

waitUntil { sleep 0.1; if !(isNil "theBoss") exitWith { true }; false };

// Prepare spawner values for civ part of city spawning (keeps original init)
{ spawner setVariable [_x + "_civ", 2] } forEach citiesX;

/* ------------------------------ endless cycle ----------------------------- */

private _loopSleep          = 0.05;   // seconds: main loop pace, for a 300 markers map it should take ~15 seconds.
private _priorityInterval   = 1;      // seconds: how often we do near-vehicle pass
private _lastPriority = 0;            // last time we ran the priority pass

// MAIN LOOP

while { true } do {
    private _now = time;

    // 1) Collect units
    _occupants = units Occupants select {  _x getVariable ["spawner", false] && _x == effectiveCommander vehicle _x && !(captive _x) };
    _invaders = units Invaders select { _x getVariable ["spawner", false] && _x == effectiveCommander vehicle _x && !(captive _x) };
    _teamplayer = units teamPlayer select { _x getVariable ["spawner", false] && _x == effectiveCommander vehicle _x && !(captive _x) };
    _teamplayer append (vehicles select {_x getVariable "originalSide" == teamPlayer && alive _x});

    private _markers = markersX + milAdministrationsX;
    {
        private _marker = _x;

        // 2) PRIORITY PASS (once per _priorityInterval seconds)
        if ((_now - _lastPriority) > _priorityInterval) then {
            _lastPriority = _now;

            private _playerList = allPlayers - entities "HeadlessClient_F";
            _players = [];
            { _players pushBackUnique vehicle _x; } forEach _playerList;

            // For each marker once per priority pass
            {
                // Skip markers already in ENABLED state (spawning/spawned)
                if (spawner getVariable [_x, DESPAWN] == ENABLED) then { continue };

                if ([_x] call _checkNearbyPlayers) then {
                    [_x, true] call _processMarker;
                };
            } forEach (_markers);
        };

        // 3) BACKGROUND SWEEP – one marker per loop, with its own sleep pacing
        private _forceAnchor = [_marker] call _checkNearbyPlayers;
        [_marker, _forceAnchor] call _processMarker;
        sleep _loopSleep;
    } forEach (_markers);
};
