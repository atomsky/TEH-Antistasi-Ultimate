params ["_unit", "_side", ["_noCaptive", false], ["_isPanic", false]];

if (!alive _unit || {isPlayer _unit}) exitWith {};
if (!local _unit) exitWith { _this remoteExecCall ["A3A_fnc_fleeToSide", _unit] };

private _damageEH = _unit getVariable ["A3U_PoW_EH_HandleDamage", -1];
if (_damageEH >= 0) then {
    _unit removeEventHandler ["HandleDamage", _damageEH];
    _unit setVariable ["A3U_PoW_EH_HandleDamage", nil, true];
};

private _phase = _unit getVariable ["TEH_powEscapePhase", ""];
if (TEH_POWshortcuts && {!_noCaptive} && {_isPanic || {group _unit getVariable ["surrenderGroup", false]}
    || {_unit getVariable ["surrendered", false] && {!isNil {_unit getVariable "A3U_PoW_unitType"}}}
    || {_phase != ""}}) then {
    _unit setVariable ["TEH_powEscapeSide", _side, true];
    if (_phase == "") then {
        _phase = ["leaving", "panic"] select _isPanic;
        _unit setVariable ["TEH_powEscapePhase", _phase, true];
    };
    if (_phase == "panic") then {
        [_unit, "arrest"] remoteExec ["A3A_fnc_flagaction", [teamPlayer, civilian], _unit];
    };
};

if (_unit getVariable ["incapacitated", false] || {lifeState _unit == "INCAPACITATED"}) exitWith {};

private _marker = respawnTeamPlayer;
if (_side != teamPlayer) then {
    private _friendly = (outposts + airportsX + resourcesX + factories + seaports + milbases) select {
        _side != sideUnknown && {sidesX getVariable [_x, sideUnknown] == _side}
    };
    private _inactive = _friendly select { spawner getVariable [_x, 2] != 0 };
    private _destinations = [_inactive, _friendly] select (_inactive isEqualTo []);
    _marker = if (_destinations isEqualTo []) then { "" } else { [_destinations, _unit] call BIS_fnc_nearestPosition };
};

// A stationary guard can panic, and a surrendered unit had its movement disabled.
_unit enableAI "ANIM";
_unit enableAI "MOVE";
_unit enableAI "PATH";
_unit stop false;
if (!_isPanic) then { _unit switchMove "" };

if (_noCaptive) then {
	_unit setVariable ["canBeIncapacitated", false, true];
	_unit setCaptive false;
}; 

if (_marker != "") then { _unit doMove (getMarkerPos _marker) };
