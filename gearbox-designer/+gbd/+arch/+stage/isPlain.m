function tf = isPlain(x)
%ISPLAIN True for plain planet bearings.
%   tf = gbd.arch.stage.isPlain(x) with x the design parameters or the legacy-form inputs
%   (planet_bearing 'plain'), or the bearing brg of a planetary stage (kind 'plain':
%   gbd.arch.stage.plainPlanetarySize). Without the field the planets run on rollers.

tf = isfield(x, 'planet_bearing') && strcmp(char(x.planet_bearing), 'plain') ...
    || isfield(x, 'kind') && strcmp(x.kind, 'plain');
end
