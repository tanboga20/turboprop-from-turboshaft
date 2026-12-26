function s = fromBox(push, before)
%FROMBOX The source text of an input that the accessory gearbox gives.
%   s = gbd.agb.fromBox() is the start of the source (gbd.params.Registry) of the distance from
%   the bearing to the propeller, overhang_mm, when the app set it for a box that stands between
%   the two (gbd.agb.again). An input with this source is no measured value: gbd.lib.origins gives
%   it the origin 'agb', the propeller's own centre of gravity stays an open question beside it,
%   and it goes away with the box or with the engine.
%
%   s = gbd.agb.fromBox(push, before) says two more things:
%     push    the moment the drive gear of the box puts on the propeller shaft, for fatigue and at
%             limit load, in whole N·m [1x2]: gbd.size.shafts sizes the shaft for it as well
%     before  {value, source} of the distance the user had entered, {NaN, ''} without one. It comes
%             back when the box is taken away (gbd.agb.readFromBox)

s = gbd.ui.str('src_agb', 'tr');
if nargin > 0 && any(push > 0)
    s = [s, sprintf(gbd.ui.str('src_agb_push', 'tr'), ceil(push))];
end
if nargin > 1 && ~isempty(before{1}) && isfinite(before{1})
    s = [s, sprintf(gbd.ui.str('src_agb_before', 'tr'), before{1}, before{2})];
end
end
