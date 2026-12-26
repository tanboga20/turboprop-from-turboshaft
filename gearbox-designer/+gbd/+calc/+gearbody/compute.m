function R = compute(res, parts)
%COMPUTE The natural frequencies of the gear bodies of a design against the frequencies of its meshes.
%   R = gbd.calc.gearbody.compute(res, parts): res is a result of gbd.run, parts the parts of its plan
%   (gbd.cad.partPlan). R has the fields
%     range     lowest and highest steady speed as shares of the rated speed. The lowest is the engine's
%               own value (gbd.lib.engineData, nlo_pct), 1 where nobody gives it. The highest is 1.03
%               times the highest continuous speed (CS-E 650(b)(1))
%     lo_known  true when the lowest speed is the engine's own
%     need      the distance asked for [%]: 10 (MIL-HDBK-1783B with Change 2, A.4.13.3: 10 percent for a
%               preliminary design)
%     safe      the safety against fatigue asked for [-], that of the shafts of the design
%     gears     one element per kind of gear, with the fields
%       id, name_tr, name_en, qty   of the part
%       part      its place in parts
%       body      gbd.calc.gearbody.section, with R_m and S_e [MPa], K_f and K_fs [-] of its material
%       E         its meshes (gbd.calc.gearbody.crossings)
%       M, X      modes and distances (gbd.calc.gearbody.modes and crossings)
%       lowest    the lowest natural frequency [Hz]
%       top       the highest frequency its meshes excite, with twice the mesh frequency [Hz]
%       worst     the row of X that decides
%       safety    the lowest safety against fatigue in resonance, over all speeds of the range widened by
%                 need; Inf when no mode lies there
%       damping   the damping, as a share of critical, from which on no resonance near the range is
%                 harmful, NaN for a gear that passes
%       state     'finding' (a resonance inside the range is harmful in the most likely case too),
%                 'unsure' (it is harmful in the worst case only), 'near' (a resonance that is harmful in
%                 the worst case lies closer than need) or 'pass'

in = res.R.in;
A = gbd.arch.parts(res);
[lo, known] = lowest(res);
R = struct('range', [lo, 1.03 * max(1, in.n_cont_max)], 'lo_known', known, 'need', 10, 'safe', in.nf_min, 'gears', []);
G = struct('id', {}, 'name_tr', {}, 'name_en', {}, 'qty', {}, 'part', {}, 'body', {}, 'E', {}, 'M', {}, 'X', {}, ...
    'lowest', {}, 'top', {}, 'worst', {}, 'safety', {}, 'damping', {}, 'state', {});
for i = 1:numel(parts)
    p = parts(i);
    if isempty(p.gear) || startsWith(p.id, 'agb')
        continue
    end
    E = meshesOf(p, parts, A);
    if isempty(E)
        continue
    end
    g = struct('id', p.id, 'name_tr', p.name_tr, 'name_en', p.name_en, 'qty', p.qty, 'part', i, ...
        'body', strength(gbd.calc.gearbody.section(p), p, in), 'E', E, 'M', [], 'X', [], 'lowest', NaN, 'top', NaN, 'worst', [], 'safety', Inf, 'damping', NaN, 'state', '');
    G(end + 1) = gbd.calc.gearbody.judge(g, R.range, R.need, R.safe); %#ok<AGROW>
end
R.gears = G;
end

function [lo, known] = lowest(res)
% The lowest steady speed of the engine as a share of its rated speed.
[lo, known] = deal(1, false);
id = '';
if isfield(res.params, 'engine_id')
    id = res.params.engine_id;
end
D = gbd.lib.engineData(id);
k = find(strcmp({D.quantity}, 'nlo_pct'), 1);
if ~isempty(id) && ~isempty(k) && D(k).value > 0
    [lo, known] = deal(min(1, D(k).value / 100), true);
end
end

function b = strength(b, p, in)
% What the core of the steel stands: the endurance limit of shaft_check for this section.
b.Rm = gbd.mat.value(p.grade, 'Rm', 20);             % as the shafts take it
[b.width, b.ke] = deal(p.gear(1).b, in.ke);
t = b.width;
if ~isempty(b.web)
    t = min(b.web(3:4));
end
b.Se = endurance(b, t);
[b.Kf, b.Kfs] = deal(in.Kf, in.Kfs);
end

function E = meshesOf(p, parts, A)
% The meshes of the part p: its teeth, its speeds [rpm] and the push of its teeth
% (gbd.calc.gearbody.response).
E = struct('z', {}, 'n', {}, 'spin', {}, 'N', {}, 'helical', {}, 'F', {}, 'tan_a', {}, 'tan_b', {}, ...
    'off', {}, 'T', {}, 'rest', {}, 'second', {}, 'label_tr', {}, 'label_en', {});
G = p.gear(1);
beta = abs(G.beta);
z = G.z;
kind = regexp(p.id, '^(sun|planet|ring)(\d?)$', 'tokens', 'once');
if ~isempty(kind)
    s = A.planetary(end);                              % one stage has no number (M1, M4)
    if ~isempty(kind{2})
        s = A.planetary(str2double(kind{2}));
    end
    nc = s.ns / (1 + s.zr / s.zs);                     % carrier; the ring stands still
    turn = (s.ns - nc) * s.zs / s.zp;                  % planet on its carrier
    f = s.in.f;
    Ft = 2000 * s.Ts / (s.N * s.m * s.zs);
    [both, T] = deal(1, 0);
    outer = secondOf(gear_geometry(min(s.zs, s.zp), max(s.zs, s.zp), s.m, G.beta, G.b, false, G.alpha_n));
    inner = secondOf(gear_geometry(s.zp, s.zr, s.m, G.beta, G.b, true, G.alpha_n));
    switch kind{1}
        case 'sun'
            [n, spin, N, T, second] = deal(s.ns - nc, s.ns, s.N, s.Ts, outer);
        case 'ring'
            [n, spin, N, second] = deal(nc, 0, s.N, inner);
        case 'planet'                                  % the sun and the ring push at once
            [n, spin, N, both, second] = deal(turn, turn - nc, 1, 2, max(outer, inner));
    end
    E(1) = struct('z', z, 'n', n, 'spin', spin, 'N', N, 'helical', beta > 0, 'F', both * (f.Kv - 1) * f.KA * Ft, ...
        'tan_a', tand(G.alpha_n) / cosd(beta), 'tan_b', tand(beta), 'off', (f.KHb - 1) * G.b / 6, 'T', T, ...
        'rest', s.Kgam - 1, 'second', second, 'label_tr', s.label_tr, 'label_en', s.label_en);
    return
end
mate = parts(strcmp({parts.id}, p.gear(1).mate));
for m = reshape(A.meshes, 1, [])
    if m.internal || isempty(mate)
        continue
    end
    if m.z1 == z && m.z2 == mate(1).gear(1).z
        [n, T] = deal(m.n1, m.T1);
    elseif m.z2 == z && m.z1 == mate(1).gear(1).z
        [n, T] = deal(m.n1 * m.z1 / m.z2, m.T1 * m.z2 / m.z1);
    else
        continue
    end
    both = max(1, mate(1).qty / p.qty);               % the pinion and the last wheel of M3 mesh with two
    E(1) = struct('z', z, 'n', n, 'spin', n, 'N', 1, 'helical', beta > 0, ...
        'F', both * (m.f.Kv - 1) * m.f.KA * 2000 * T / G.d, 'tan_a', tand(G.alpha_n) / cosd(beta), 'tan_b', tand(beta), ...
        'off', (m.f.KHb - 1) * G.b / 6, 'T', both * T, 'rest', 0, ...
        'second', secondOf(gear_geometry(min(m.z1, m.z2), max(m.z1, m.z2), G.mn, beta, G.b, false, G.alpha_n)), ...
        'label_tr', m.label_tr, 'label_en', m.label_en);
end
end

function s = secondOf(g)
% The push twice per tooth as a share of that once per tooth. Both come from the changing length of
% the contact lines, whose part k goes with sinc(k eps_alpha) sinc(k eps_beta) (Velex, On the modelling
% of spur and helical gear dynamic behaviour, 2012, equation 26): that of 2 over that of 1.
s = abs(cos(pi * real(g.eps_alpha)) * cos(pi * g.eps_beta));
end
