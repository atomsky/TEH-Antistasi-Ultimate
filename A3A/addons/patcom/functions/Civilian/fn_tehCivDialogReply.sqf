// Display the server's response in the requesting player's language.
params [["_unit", objNull, [objNull]], ["_key", "", [""]]];

if (!hasInterface || {isNull _unit} || {remoteExecutedOwner != 2}) exitWith {};
_unit globalChat localize _key;
