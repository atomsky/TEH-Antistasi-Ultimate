params ["_town"];

private _lost = false;
// Roster mutation uses the same server path as a combat casualty.
isNil {
    if (sidesX getVariable [_town, sideUnknown] != teamPlayer) exitWith {};
    if (spawner getVariable [_town, 0] != 2 || {spawner getVariable [_town + "_civ", 0] != 2}) exitWith {};
    if (garrisonIsChanging) exitWith {};

    private _roster = garrison getVariable [_town, []];
    if (_roster isEqualTo [] || {random 100 >= (missionNamespace getVariable ["TEH_policeLossChance", 5])}) exitWith {};
    [selectRandom _roster, teamPlayer, _town, -1] call A3A_fnc_garrisonUpdate;
    _lost = true;
};
if (_lost) then {
    ["TaskFailed", ["", format [localize "STR_TEH_POLICE_LOSS", [_town] call A3A_fnc_localizar]]] remoteExec ["BIS_fnc_showNotification", teamPlayer];
};

private _required = [_town] call A3A_fnc_townPoliceRequirement;
private _staffed = count (garrison getVariable [_town, []]);
if (_staffed >= _required) exitWith {};

private _penalty = (1 - _staffed / _required) * (missionNamespace getVariable ["TEH_policeMaxPenalty", 3]);
if (_penalty > 0) then {
    [0, -_penalty, _town, false, false, teamPlayer] call A3A_fnc_citySupportChange;
};
