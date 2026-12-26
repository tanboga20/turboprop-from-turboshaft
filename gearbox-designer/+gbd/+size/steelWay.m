function c = steelWay(sized, in, lang)
%STEELWAY The steel of the bearings as a way out where a bearing's life decides a shaft.
%   c = gbd.size.steelWay(sized, in, lang) is a 1x1 cell with one text when the life of a bearing
%   made a shaft of sized (gbd.size.apply) thicker, or still fails there, and the bearings of the
%   shafts have catalogue steel (in.a_steel, gbd.arch.steelFactors); else it is empty. The text
%   says how many times longer a bearing of vacuum-melted steel lasts and how much smaller the
%   load rating it needs is. It searches nothing: how thin the shaft then gets shows only the design with
%   that steel.

c = cell(1, 0);
if isfield(in, 'a_steel') && in.a_steel.roller > 1
    return
end
if any(arrayfun(@(t) any(ismember(t.causes, {'bearing', 'heat'})), sized.table))
    s = gbd.calc.bearing.steel('cevm', 'cyl_roller');
    n = @(x) gbd.ui.fmt(x, lang, 'Significant', 2);
    c = {sprintf(gbd.ui.str('bearing_way_steel', lang), n(s.a), n(100 * (1 - s.a^(-1 / s.p))))};
end
end
