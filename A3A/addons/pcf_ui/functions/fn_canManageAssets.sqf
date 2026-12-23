#include "..\script_component.hpp"

params ["_marker"];

if ((_marker find "Dum") isEqualTo 0) then {
    _marker = _marker select [3];
};

PCF_EnableResourceUpgrade
&& { _marker in (resourcesX + factories) }
&& { sidesX getVariable [_marker, sideUnknown] isEqualTo teamPlayer }
&& { !(_marker in destroyedSites) };
