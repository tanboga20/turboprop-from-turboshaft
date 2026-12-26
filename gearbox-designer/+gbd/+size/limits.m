function lim = limits()
%LIMITS The limits gbd.size.shafts sizes the shafts for, each from the page that checks it.
%   lim = gbd.size.limits() has the fields
%     deflection  the bending at the gear [mm], from the shaft page (Dudley's Handbook, 4th
%                 edition, chapter 7)
%     tilt        the tilt in a roller bearing [mrad]: 4 minutes of arc, ISO 16281:2025, 4.3, as
%                 on the bearing page
%     thin        the largest bore as a share of the outer diameter (assumption of the app: the
%                 beam formulas do not judge a thinner wall)
%     more        the largest step up of a diameter [mm] that is tried
%     rounds      how often the design is built again at most

persistent y
if isempty(y)
    d = gbd.calc.defaults(gbd.calc.shaft.spec());
    y = d.ylim_mm;
end
lim = struct('deflection', y, 'tilt', 1000 * gbd.audit.limit('roller_tilt', 'N') / 60 * pi / 180, ...
    'thin', 0.75, 'more', 60, 'rounds', 4);
end
