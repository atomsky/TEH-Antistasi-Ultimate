/*
	Author: Jeroen Notenbomer

	Description:
	Return a array of all items that are in a inventory of a vehicle/crate in the form of the jna_datalist

	Parameter(s):
	VEHICLE with a inventory

	Returns:
	ARRAY of arrays of arrays of items and amounts
*/


#include "\a3\ui_f\hpp\definedikcodes.inc"
#include "\a3\ui_f\hpp\defineresincldesign.inc"
#include "tehBulletPile.inc"

private["_array","_addToArray","_unloadContainer"];
params ["_container", ["_isPlayer", false], ["_normalizedLoot", false, [false, []]]];

_array = [[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[]];

_addToArray = {
	private ["_array","_index","_item","_amount"];
	_array = _this select 0;
	_index = _this select 1;
	_item = _this select 2;
	_amount = _this select 3;

	if!(_index == -1 || _item isEqualTo ""|| _amount == 0)then{
		_array set [_index,[_array select _index,[_item,_amount]] call jn_fnc_arsenal_addToArray];
	};
};

// Loot Vehicle already extracted and normalized these items and partial magazines.
if (_normalizedLoot isEqualType []) exitWith {
	_normalizedLoot params ["_items", "_backpacks", "_magazines"];
	{
		[_array, _x call jn_fnc_arsenal_itemType, _x, 1] call _addToArray;
	} forEach _items;
	{
		[_array, IDC_RSCDISPLAYARSENAL_TAB_BACKPACK, _x, 1] call _addToArray;
	} forEach _backpacks;
	{
		_x params ["_magazine", "_rounds"];
		private _ammo = getText (configFile >> "CfgMagazines" >> _magazine >> "ammo");
		[_array, IDC_RSCDISPLAYARSENAL_TAB_CARGOMAGALL, _magazine, 1] call _addToArray;
		[_array, IDC_RSCDISPLAYARSENAL_TAB_CARGOBULLET, _ammo, _rounds] call _addToArray;
	} forEach _magazines;
	_array
};

//recursion function to check all sub containers
_unloadContainer = {
	_container_sub = _this;

	//magazines(exl. loaded ones)
	_mags = [magazinesAmmoCargo _container_sub, magazinesAmmo _container_sub] select (_isPlayer);
	{
		_mag = _x select 0;
		_ammoCount = _x select 1;
		_ammo = getText(configFile >> "CfgMagazines" >> _mag >> "ammo");
		
		//adding one mag
		[_array,IDC_RSCDISPLAYARSENAL_TAB_CARGOMAGALL,_mag,1] call _addToArray;
		
		//adding all bullets
		[_array,IDC_RSCDISPLAYARSENAL_TAB_CARGOBULLET,_ammo,_ammoCount] call _addToArray;
	} forEach _mags;

	//items
	_items = [itemCargo _container_sub, (items _container_sub) + (assignedItems player)] select (_isPlayer);
	{
		_item = _x;
		_index = _item call jn_fnc_arsenal_itemType;
		[_array,_index,_item,1]call _addToArray;
	} forEach _items;

	//backpacks
	_backpacks = [backpackCargo _container_sub, [backpack _container_sub]] select (_isPlayer);
	{
		_item = _x call A3A_fnc_basicBackpack;
		_index = IDC_RSCDISPLAYARSENAL_TAB_BACKPACK;
		[_array,_index,_item,1]call _addToArray;
	} forEach _backpacks;

	//weapons and attachmetns
	_attItems = [weaponsItemsCargo _container_sub, weaponsItems _container_sub] select (_isPlayer);
	// [["arifle_TRG21_GL_F","","","optic_dms",["ammo"],""]]
	{
		{
			private["_index","_item","_amount"];
			if(typename _x  isEqualTo "ARRAY")then{
				if(count _x > 0)then{
					_mag = _x select 0;
					_ammoCount = _x select 1;
					_ammo = getText(configFile >> "CfgMagazines" >> _mag >> "ammo");
					
					//adding one mag
					[_array,IDC_RSCDISPLAYARSENAL_TAB_CARGOMAGALL,_mag,1] call _addToArray;
					
					//adding all bullets
					[_array,IDC_RSCDISPLAYARSENAL_TAB_CARGOBULLET,_ammo,_ammoCount] call _addToArray;
				};
			}else{
				if(_x isNotEqualTo "")then{
					_item = _x;
					_amount = 1;
					_index = _item call jn_fnc_arsenal_itemType;

					if(_index in [IDC_RSCDISPLAYARSENAL_TAB_PRIMARYWEAPON, IDC_RSCDISPLAYARSENAL_TAB_SECONDARYWEAPON, IDC_RSCDISPLAYARSENAL_TAB_HANDGUN])then{
						_item = _x call bis_fnc_baseWeapon;
					};


					if(_index != -1)then{
						[_array,_index,_item,_amount]call _addToArray;
					};
				};
			};
		}forEach _x;
	}forEach _attItems;



	//sub containers;
	if (_isPlayer) then {
		{
			_item = _x;
			if (_x isNotEqualTo "") then {
				_index = _item call jn_fnc_arsenal_itemType;
				[_array,_index,_item,1]call _addToArray;
			};
		} forEach [uniform _container_sub, vest _container_sub, headgear _container_sub, goggles _container_sub];
	} else {
		{
			_x select 1 call _unloadContainer;
		} forEach (everyContainer _container_sub);
	};
};

//startloop
_container call _unloadContainer;

//return array of items
_array;
