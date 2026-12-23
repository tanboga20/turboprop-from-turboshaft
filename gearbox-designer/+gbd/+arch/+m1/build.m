function [L, why] = build(in, t, s, ~, ~)
%BUILD The design of M1 with the tooth set and the sized stages given.
%   [L, why] = gbd.arch.m1.build(in, t, s)
%
%   The handle build of the architecture (gbd.arch.catalog). in are its legacy-form inputs
%   (gbd.arch.m1.toLegacyInputs), t the tooth set (L.t of a design: legacy tooth_set_check)
%   and s the two stages, {s1, s2}: the offset stage (gbd.arch.stage.parallelSize) and the
%   planetary stage at the sun torque T_design u_1 and speed n_out/u_1
%   (gbd.arch.stage.planetarySize), or either as gbd.arch.stage.variant sizes it. L is the
%   design as gbd.arch.m1.run keeps it: the output of legacy rgb_layout with its key; []
%   when a shaft finds no diameter, a bearing exceeds DN_max, a shaft misses its critical
%   speed margin or a gear does not fit on its shaft. why is then the cause and its reading,
%   {cause, reading} (gbd.arch.select.causes: shaft, DN, critical, fit), else {}. The limits
%   of the selection, the pitch line speeds and the smallest axis offset, are not checked
%   here: they stand in the key.

L = rgb_layout(t, s{1}, s{2}, in);
if isempty(L)
    why = {'shaft', []};
    if nargout > 1
        why{2} = shaftReading(t, s{1}, in);
    end
elseif ~L.checks_ok
    why = limitOf(L, in);
else
    why = gbd.arch.layout.gearFit(gearsOf(L), shaftsOf(L));
end
if ~isempty(why)
    L = [];
    return
end
L = withKeys(L, in);
end

function why = limitOf(L, in)
% The DN limit or, when every bearing keeps it, the critical speed margin the design L
% misses, with the shaft furthest beyond it.
if any([L.inp.roller.DN, L.mid.roller.DN, L.prop.QJ.DN] > in.DN_max)
    why = {'DN', gbd.arch.select.reading({
        'DN',  L.inp.roller.DN,  '<=', in.DN_max, 'mm·rpm'
        'DN',  L.mid.roller.DN,  '<=', in.DN_max, 'mm·rpm'
        'DN',  L.prop.QJ.DN,     '<=', in.DN_max, 'mm·rpm'}, {'in', 'mid', 'prop'})};
    return
end
k = in.ncr_margin * in.n_cont_max;          % the margin of the critical speeds (DYN-01)
why = {'critical', gbd.arch.select.reading({
    'n_crit',  L.inp.n_cr,   '>=', k * L.inp.n,    'rpm'
    'n_crit',  L.mid.n_cr,   '>=', k * L.mid.n,    'rpm'
    'n_crit',  L.prop.n_cr,  '>=', k * in.n_prop,  'rpm'}, {'in', 'mid', 'prop'})};
end
