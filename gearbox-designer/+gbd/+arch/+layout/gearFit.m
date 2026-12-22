function [why, rims] = gearFit(gears, d_o)
%GEARFIT Whether each gear of a design fits on its shaft, and the rim under its root.
%   [why, rims] = gbd.arch.layout.gearFit(gears, d_o)
%
%   The rim between the root circle of a gear and the outer diameter of its shaft is
%   s_R = (d_f - d_o)/2, with d_f = d - 2.5 m_n the root diameter of a gear without
%   profile shift (the dedendum 1.25 m_n of the ISO 53 basic rack the stages are sized
%   with: ISO 53:1998, Table 2; legacy gear_geometry.m) and d_o the outer diameter of its
%   shaft. The stages rate every gear with the rim factor Y_B = 1 (gbd.calc.gearpair.rate),
%   which ISO 6336-3:2019, (68) gives from s_R/h_t = 1.2 on, h_t = h_aP + h_fP = 2.25 m_n
%   the tooth depth of that rack. For each gear:
%     d_f < d_o (s_R < 0)   its root circle lies inside the shaft: the gear can be neither
%                           fitted on the shaft nor cut on it, and the design is not valid
%                           (cause fit);
%     0 <= s_R < 1.2 h_t    it fits as an integral pinion: it has to be cut on its shaft;
%                           only with s_R/h_t >= 0.5, the lower limit of (68), can it
%                           instead be rated with Y_B > 1 (a note of the guide of
%                           layout.shafts, not a failure);
%     s_R >= 1.2 h_t        it sits on its shaft with the rim its rating takes.
%   gears is a struct array, one element per gear, with the fields name (its tag in the
%   readings: '1' gives d_f,1 and s_R,1), shaft (the code of the shaft it sits on: 'in',
%   'mid' or 'prop'), d (pitch diameter [mm]) and m (normal module [mm]); d_o a struct
%   with the outer diameter of each of these shafts by its code [mm]. why is {} when
%   every gear fits, else {'fit', reading} for gbd.arch.select.countCause: the reading
%   (gbd.arch.select.reading) of d_f,<name> against d_o of its shaft [mm], the gear with
%   the smallest d_f/d_o named. rims is a struct array, one element per gear in the
%   order of gears, with the fields name, shaft, d_f, d_o, s_R and s_min = 1.2 h_t [mm]
%   and integral (true for 0 <= s_R < s_min), from which the guides of layout.shafts
%   name the integral pinions (gbd.arch.entries.shafts, txt.guide.rims).
%   Every architecture checks its gears with it: M0, M2, M3 and M4 in
%   gbd.arch.layout.shaftFailure, M1 in the search of gbd.arch.m1.run.

why = {};
rims = struct('name', {}, 'shaft', {}, 'd_f', {}, 'd_o', {}, 's_R', {}, 's_min', {}, 'integral', {});
if isempty(gears)
    return
end
gears = reshape(gears, [], 1);
rows = cell(numel(gears), 5);
for k = 1:numel(gears)
    g = gears(k);
    d_f = g.d - 2.5 * g.m;
    s_R = (d_f - d_o.(g.shaft)) / 2;
    s_min = 1.2 * 2.25 * g.m;
    rims(k) = struct('name', g.name, 'shaft', g.shaft, 'd_f', d_f, 'd_o', d_o.(g.shaft), 's_R', s_R, ...
        's_min', s_min, 'integral', s_R >= 0 && s_R < s_min);
    rows(k, :) = {['d_f,' g.name], d_f, '>=', d_o.(g.shaft), 'mm'};
end
rims = reshape(rims, 1, []);
r = gbd.arch.select.reading(rows, {gears.shaft}');
if r.margin < 1
    why = {'fit', r};
end
end
