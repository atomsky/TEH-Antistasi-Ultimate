private _rebelBases = [];
private _markerMap = createHashMap;
private _emptyCycle = 0;
private _emptyMarkers = [];

while { true } do {
	private _civReveal = (TEH_WarTierZero && !(player getVariable["TEH_Rebel",false]));
	private _reconUAV = (missionNamespace getVariable["UAVreconTimer",0] > time);
	private _activeVehicles = [];
    
	if ([player] call A3A_fnc_hasRadio || _civReveal) then {
		private _rebelBases = (airportsX + outposts + seaports + factories + resourcesX + milbases) select { sidesX getVariable _x == teamPlayer };
		_rebelBases pushBack "Synd_HQ";
		private _rebelWatch = watchpostsFIA;
		{
			
			if (!_civReveal && ((side _x == Invaders) || (side _x == Occupants))) then {
				private _lead = leader _x;
				private _pos = getPosATL _lead;
				private _veh = vehicle _lead;
				
				//Flag to hide an active group
				//This particular case is about dead/surrendered group
				private _hide = side _lead isNotEqualTo side _x;
				
				private _infantry = false;
				private _statics = false;
				//if squad is sharing a ride, don't draw it.
				private _typeX = switch (true) do {
					case (_veh isKindOf "UAV_02_base_F" || _veh isKindOf "UAV"): { "uav" };
					case (_veh isKindOf "Helicopter"): { "air" };
					case (_veh isKindOf "Tank"): { "armor" };
					case (_veh isKindOf "Wheeled_APC_F"): { "mech_inf" };
					case (_veh isKindOf "Truck" || _veh isKindOf "Car"): { "motor_inf" };
					case (_veh isKindOf "Plane_Base_F"): { "plane" };
					case (_veh isKindOf "Boat_F"): { "naval" };
					case (_veh isKindOf "StaticMortar" || _veh isKindOf "StaticCannon" || _veh isKindOf "B_Ship_MRLS_01_F"): {"mortar"};
					case (_veh isKindOf "StaticWeapon"): { _statics = true; "antiair" };
					case (_veh isKindOf "Man"): { _infantry = true; "inf" };
					default { "unknown" };
				};

				
				if (_veh in _activeVehicles) then {
					_hide = true;
				} else {
					if (!_infantry) then {
						_activeVehicles pushBack _veh;
					};
				};

				//Get marker name (e.g. reveal-R Alpha 1-1)
				private _mrkName = format ["reveal-%1", _x];
				private _mrk = _mrkName;
				
				if (_infantry && _x getVariable ["hiddenGroup", false]) then {
					_hide = true;
				};
				
				if ((_statics || _infantry) && {!_hide} && {!_reconUAV}) then {
					private _nearBase =
						TEH_squadMarkersBase > 0
						&& {!(_rebelBases isEqualTo [])}
						&& {
							private _loc = [_rebelBases, _pos] call BIS_fnc_nearestPosition;
							_pos distance2D (getMarkerPos _loc) <= TEH_squadMarkersBase
						};

					private _nearWatch =
						!_nearBase
						&& {TEH_squadMarkersWP > 0}
						&& {!(_rebelWatch isEqualTo [])}
						&& {
							private _loc = [_rebelWatch, _pos] call BIS_fnc_nearestPosition;
							_pos distance2D (getMarkerPos _loc) <= TEH_squadMarkersWP
						};

					_hide = !(_nearBase || _nearWatch);
				};

				// -1 - not tracked, 0 - expired, 1 - active
				private _status = _markerMap getOrDefault [_mrkName, -1]; 

				if (_hide) then {
					_mrk setMarkerAlphaLocal 0;
				} else {
					private _formatX = if (side _x == Occupants) then {"b"} else {"o"};
					private _color = if (side _x == Occupants) then { colorOccupants } else { colorInvaders };
					
					if (_status == -1) then {
						_mrk = createMarkerLocal [_mrkName, _pos];
						_mrk setMarkerColorLocal _color;
						_mrk setMarkerTextLocal ((str _x) select [2]);
						
					} else {
						_mrk setMarkerPosLocal _pos;
					};
					
					//set marker as active
					_markerMap set [_mrkName, 1];
					
					//if group is recreated or leaves vehicle
					_mrk setMarkerTypeLocal format ["%1_%2", _formatX, _typeX];
					
					//squad getting out of the car should be resized
					if (!_infantry) then {
						_mrk setMarkerSizeLocal [1.2,1.2];
					} else {
						_mrk setMarkerSizeLocal [0.8,0.8];
					};
					
					if (!_infantry) then {
						_mrk setMarkerAlphaLocal 1;
					} else {
						_mrk setMarkerAlphaLocal 0.66;
					};
				};
			};
			if (_civReveal and side _x == Civilian) then {
				private _lead = leader _x;
				private _mrkName = format ["reveal-%1", _x];
				private _status = _markerMap getOrDefault [_mrkName, -1];

				private _show =
					alive _lead
					&& {side _lead isEqualTo civilian}
					&& {vehicle _lead isEqualTo _lead}
					&& {_lead distance2D player <= 1000};

				if (!_show) then {
					_mrkName setMarkerAlphaLocal 0;
				} else {
					private _pos = getPosATL _lead;
					private _mrk = _mrkName;

					if (_status isEqualTo -1) then {
						_mrk = createMarkerLocal [_mrkName, _pos];
						_mrk setMarkerTypeLocal "n_inf";
						_mrk setMarkerColorLocal "ColorCivilian";
						_mrk setMarkerSizeLocal [0.75, 0.75];
						_mrk setMarkerTextLocal "";
					} else {
						_mrk setMarkerPosLocal _pos;
					};

					_mrk setMarkerAlphaLocal 0.66;
					_markerMap set [_mrkName, 1];
				};
			};
		} forEach allGroups;
	};

	// Garbage collection pass
	{
		private _mrk = _x;
		private _status = _markerMap get _x;
		if (_status == 1) then {
			_markerMap set [_mrk, 0];  // Mark for next cycle
		} else {
			_mrk setMarkerAlphaLocal 0;  // Hide stale marker
		};
	} forEach _markerMap;

	sleep 15;
	_emptyCycle = _emptyCycle + 1;

	if (_emptyCycle > 3) then {
		_emptyCycle = 0;

		{
			deleteMarkerLocal _x;
		} forEach _emptyMarkers;
		_emptyMarkers = [];

		{
			private _veh = _x;
			private _side = _veh getVariable ["ownerSide", sideUnknown];

			if (
				alive _veh
				&& {_side in [Invaders, Occupants, teamPlayer]}
				&& {(crew _veh findIf {alive _x}) == -1}
			) then {
				private _typeX = switch (true) do {
					case (_veh isKindOf "Helicopter"): { "air" };
					case (_veh isKindOf "Tank"): { "armor" };
					case (_veh isKindOf "Wheeled_APC_F"): { "mech_inf" };
					case (_veh isKindOf "Truck" || _veh isKindOf "Car"): { "motor_inf" };
					case (_veh isKindOf "Plane_Base_F"): { "plane" };
					case (_veh isKindOf "Boat_F"): { "naval" };
					default { "unknown" };
				};

				if (_typeX isNotEqualTo "unknown") then {
					private _mrkName = format ["reveal-empty-%1", netId _veh];

					private _formatX = switch (_side) do {
						case Occupants: { "b" };
						case Invaders: { "o" };
						default { "n" };
					};

					private _color = switch (_side) do {
						case Occupants: { colorOccupants };
						case Invaders: { colorInvaders };
						default { colorTeamPlayer };
					};

					private _mrk = createMarkerLocal [_mrkName, getPosATL _veh];
					_mrk setMarkerTypeLocal format ["%1_%2", _formatX, _typeX];
					_mrk setMarkerColorLocal _color;
					_mrk setMarkerSizeLocal [0.75, 0.75];
					_mrk setMarkerAlphaLocal 0.5;

					_emptyMarkers pushBack _mrk;
				};
			};
		} forEach vehicles;
	};
};

// remove all
{
	private _mrk = _x;
	deleteMarkerLocal _mrk;
} forEach _markerMap;
