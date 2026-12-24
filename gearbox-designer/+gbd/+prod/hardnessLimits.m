function L = hardnessLimits(h, field)
%HARDNESSLIMITS The hardness a treated part must have, both limits in one unit.
%   L = gbd.prod.hardnessLimits(h, field): h a heat treatment (gbd.prod.heat), field 'case_HRC'
%   for the surface or 'core_HRC' for the core, which of a part hard all through is its one
%   hardness. The inspection plan and the route both take their limits from here. Fields of L:
%     lo, hi   the limits, NaN for none
%     unit     'HV' or 'HRC', of both
%     from     'check': lo is what the check of h asks for, hi what the surface or the core
%              of this kind may reach; 'grade': the band the maker gives for the steel, where
%              nothing in the design asks for a hardness
%     band     [lo hi] of the steel in HRC, NaN where the catalogue has none
%   The upper limits [HV]:
%     800   carburized tooth, 900 nitrided tooth: ISO 6336-5:2016, Table 1 (free preview of
%           iTeh): the strength of the design holds up to them. Harder is brittle and cracks
%           easily in grinding
%     840   raceway: Schaeffler medias, "Design of bearing arrangements" (read 2026-12-22),
%           670 to 840 HV for surface-hardened steels
%   and 44 HRC for the core of a carburized tooth, an assumption of the app: NASA TP-1390
%   (1979), p. 8, found a core of 45 HRC excessive and brittle in teeth of CBS 600.

x = h.(field);
L = struct('lo', x(1), 'hi', x(end), 'unit', 'HRC', 'from', 'grade', 'band', x([1 end]));
id = 'surface_hardness';
if strcmp(field, 'core_HRC') && ~strcmp(h.process, 'through')
    id = 'core_hardness';                  % a part hard all through has one hardness
end
c = h.checks(strcmp({h.checks.id}, id));
if isempty(c) || ~isfinite(c(1).limit)
    return
end
most = 840;
if strcmp(id, 'core_hardness')
    most = 44;
elseif ~isempty(h.iso_grade)               % teeth
    most = 800;
    if strcmp(h.process, 'nitride')
        most = 900;
    end
end
[L.lo, L.hi, L.unit, L.from] = deal(c(1).limit, most, c(1).unit, 'check');
end
