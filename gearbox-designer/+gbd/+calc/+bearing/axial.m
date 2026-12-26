function s = axial(type, b, L)
%AXIAL Whether a bearing type can carry the direction of a load.
%   s = gbd.calc.bearing.axial(type, b, L)
%     type  a type of gbd.calc.bearing.factors().types
%     b     C0 [N], d and D [mm] of the bearing (used for a deep groove bearing only; a
%           bearing not chosen yet has C0 Inf)
%     L     spectrum (rows [t F_r F_a]) and Fa0 of gbd.calc.bearing.life
%   A load the type cannot carry does not show in its rating life, so it is judged here
%   (F.axial of the factor tables, data/bearing_axial.csv, the makers' pages):
%     cyl_roller   no axial load at all, in the duty or the static load: the rings of an NU
%                  bearing slide along each other
%     deep_groove  at most 0.5 C0, or 0.25 C0 for a bore of at most 12 mm or a light series.
%                  SKF gives the limit for an axial load alone; the app holds every axial
%                  load to it (assumption). A series is light when its outside diameter is
%                  below that of the series 62 for its bore (catalogue, linear between bores)
%     four_point   at least 1.27 F_r in every step of the duty with load: below it the balls
%                  touch the raceways at more than two points and slide
%     angular_40   at least 1.14 F_r in every such step: a radial load alone induces an axial
%                  load of about this size, which pushes the rings apart. It belongs to the
%                  load of the bearing, and a second bearing has to hold it. The number is the
%                  e of the type (assumption: SKF asks for this load, its table of the
%                  numbers was not read)
%   s has the fields
%     ok       true when the type can carry the load
%     rule     'none' (no axial load allowed), 'most' (at most a share of C0) or 'least' (at
%              least a multiple of F_r)
%     value    the axial load that decides [N]: the largest one, or for 'least' that of the
%              step with the worst ratio
%     limit    its limit [N]
%     factor   the factor of the limit, on C0 or F_r
%     Fr       for 'least' the radial load of that step [N], else NaN
%     field    where the load stands: 'load_spectrum' or 'Fa0_N'
%     ratio    limit over value for 'least', value over limit for the others: above 1 fails,
%              Inf where the load has the wrong direction altogether

F = gbd.calc.bearing.factors();
rule = F.axial_of.(char(type));
duty = [L.spectrum(L.spectrum(:, 1) > 0, 2:3); 0 0];
s = struct('ok', false, 'rule', 'least', 'value', NaN, 'limit', NaN, 'factor', NaN, 'Fr', NaN, ...
    'field', 'load_spectrum', 'ratio', NaN);
if ~isnan(rule.Fa_Fr_min)
    s.factor = rule.Fa_Fr_min;
    lack = s.factor * duty(:, 1) ./ duty(:, 2);
    lack(duty(:, 1) == 0) = 0;          % no radial load, or none at all
    [~, k] = sortrows([lack, duty(:, 1)], 'descend');
    [s.Fr, s.value] = deal(duty(k(1), 1), duty(k(1), 2));
    s.limit = s.factor * s.Fr;
    s.ok = s.value >= s.limit;
    s.ratio = s.limit / s.value;
else
    s.rule = 'most';
    s.factor = rule.Fa_C0_max;
    if light(b)
        s.factor = rule.Fa_C0_light;
    end
    s.limit = s.factor * b.C0;
    if s.factor == 0
        s.rule = 'none';
        s.limit = 0;
    end
    s.value = max(duty(:, 2));
    if L.Fa0 > s.value
        [s.value, s.field] = deal(L.Fa0, 'Fa0_N');
    end
    s.ok = s.value <= s.limit;
    s.ratio = s.value / s.limit;
end
if s.ok && isnan(s.ratio)
    s.ratio = 0;                        % 0/0: no load
end
end

function tf = light(b)
% Whether a deep groove bearing is small or of a light series.
persistent T                                % the series 62
tf = b.d <= 12;
if ~tf && ~isnan(b.D)
    if isempty(T)
        T = gbd.calc.bearing.catalog();
        T = struct('d', T.d(T.series == "62"), 'D', T.D(T.series == "62"));
    end
    d = min(max(b.d, min(T.d)), max(T.d));
    tf = b.D < interp1(T.d, T.D, d) * b.d / d - 1e-9;
end
end
