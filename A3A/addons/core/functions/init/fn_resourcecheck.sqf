#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()
if (!isServer) exitWith {
    Error("Server-only function miscalled");
};


A3A_tick_time = 600;
A3A_tick_continue = true;

private _blackMarketConditions = call A3A_fnc_resourceCheck_initBM;
private _missionChances = [5, 5];

while {A3A_tick_continue} do {
    private _nextTick = time + A3A_tick_time;
    waitUntil [{!A3A_tick_continue || {time >= _nextTick && {A3A_activePlayerCount > 0}}}, -1, 15];
    if (!A3A_tick_continue) exitWith {};

    _missionChances = [_blackMarketConditions, _missionChances] call A3A_fnc_resourceCheck_main;
    [CBA_EVENT_SERVER_RESOURCE_CHECK_DONE, []] call FUNCMAIN(triggerLocalEvent);
};
