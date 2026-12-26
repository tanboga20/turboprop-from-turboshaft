function [d, other] = leanProp(code, S, in, run)
%LEANPROP The lightest propeller shaft the designs of M1, M2 or M4 can get, [d_o d_i] [mm].
%   [d, other] = leanProp(code, S, in, run): S are the inputs of the run, in the sizing inputs of
%   the search and run the candidate of the architecture code in the result it starts from, or [].
%
%   No gear loads this shaft, so its loads, its bearings and every condition on it are the same in
%   each design. When gbd.size.shafts has sized it in the design of the run, the sections lighter
%   than its choice break a condition, and they do so in every design. Then d is that choice. Without
%   it, or where a natural frequency or the temperatures asked for it, d is the lightest section that
%   gbd.size.sections allows. other has the sections up to CLOSE heavier, a row each: how much the
%   coupling and the hub of the carrier weigh with them hangs a little on the last stage, so one of
%   them may be the lightest of another design. d is [] when no diameter is enough.

CLOSE = 1;                                  % [kg], more than that difference can be
if isfield(in, 'sized') && isfield(in.sized, 'prop')
    in.sized = rmfield(in.sized, 'prop');
end
in.nose_room = gbd.cad.plan.flangeRoom(S);  % what the nose of the flange may take, as in gbd.size.shafts
[d, other] = deal([], zeros(0, 2));
p = gbd.arch.layout.propShaft(in);
if isempty(p)
    return
end
s = struct('key', 'prop', 'd_o', p.sh.d_o, 'T', in.T_prop, 'M_alt', p.M_alt, 'F_a', in.thrust, ...
    'T_lim', in.K_over * in.T_prop, 'M_lim', p.M_lim, 'F_a_lim', in.thrust);
G = gbd.size.sections(s, in);
if isempty(run) || ~isfield(run.R, 'best') || isempty(run.R.best)
    [d, other] = deal([p.sh.d_o, p.sh.d_i], G);
    return
end
L = run.R.best;
d = [L.prop.sh.d_o, L.prop.sh.d_i];
m = arrayfun(@(k) weighed(code, L, run.R.in, G(k, :)), 1:size(G, 1)).';
own = weighed(code, L, run.R.in, d);
if ~chosen(run.R)
    [own, k] = min([m; own]);
    G(end + 1, :) = d;
    [d, m] = deal(G(k, :), [m; Inf]);
end
other = G(m >= own - 1e-6 & m <= own + CLOSE & any(G ~= d, 2), :);
end

function m = weighed(code, L, in, d)
% The mass of the design L with a propeller shaft of [d_o d_i] = d.
[L.prop.sh.d_o, L.prop.sh.d_i] = deal(d(1), d(2));
m = gbd.arch.layout.drawnMass(code, L, in).total;
end

function tf = chosen(R)
% Whether the sizing has chosen the propeller shaft of the design for the conditions on it alone.
tf = isfield(R, 'sized') && ~isempty(R.sized.table) && ~(R.sized.rounds > 1 && ~isnan(R.sized.torsion(1)));
if tf
    T = R.sized.table(strcmp({R.sized.table.key}, 'prop'));
    tf = ~isempty(T) && ~any(ismember(T.causes, {'torsion', 'heat'}));
end
end
