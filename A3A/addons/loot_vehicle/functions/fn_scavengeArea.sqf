params ["_marker"];

private _shape = markerShape _marker;
private _position = getMarkerPos _marker;
if (_shape in ["ELLIPSE", "RECTANGLE"]) exitWith {
    markerSize _marker params ["_width", "_height"];
    [_position, _width, _height, markerDir _marker, _shape == "RECTANGLE"]
};

// Point locations use the same minimum radius as the standard zone unit count.
[_position, 50, 50, 0, false]
