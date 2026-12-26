function [best, near] = lightestSet(sets, sizeOf, massOf, v_max)
%LIGHTESTSET The lightest valid stage of the tooth sets of a stage-level check.
%   [best, near] = gbd.validate.lightestSet(sets, sizeOf, massOf, v_max)
%
%   sets is the struct array of the tooth sets of the stage, sizeOf a handle [s, why] =
%   sizeOf(t) that sizes set t (gbd.arch.stage.planetarySize: s empty and why the cause
%   when no module passes), massOf a handle m = massOf(t, s) [kg], and v_max [m/s] the
%   pitch line speed limit of the stage (100 m/s for a spur stage: NASA RP-1152, Table 1,
%   PDF p. 9, footnote a, as gbd.arch.m4.run takes it). A set is valid when it sizes and
%   its sun-planet pitch line speed s.r_sp.v is at most v_max: the rules of the
%   architecture's own selection, so the stage-level check takes the set the
%   architecture would take.
%   best is the lightest valid set, a struct with t, s and mass; [] when none is valid.
%   near is the set nearest to passing among those that are not valid, a struct with t
%   and why (why.reading as gbd.arch.select.reading; a set that sizes but runs too fast
%   reads v_sp against v_max); [] when every set is valid. Used by gbd.validate.run.

best = [];
near = [];
for t = reshape(sets, 1, [])
    [s, why] = sizeOf(t);
    if ~isempty(s) && s.r_sp.v > v_max
        why = struct('cause', 'plv', ...
            'reading', gbd.arch.select.reading({'v_sp', s.r_sp.v, '<=', v_max, 'm/s'}));
        s = [];
    end
    if ~isempty(s)
        m = massOf(t, s);
        if isempty(best) || m < best.mass
            best = struct('t', t, 's', s, 'mass', m);
        end
    elseif isempty(near) || why.reading.margin > near.why.reading.margin
        near = struct('t', t, 'why', why);
    end
end
end
