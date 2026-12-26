function P = parts(B, in)
%PARTS The meshes, shafts and bearings of an accessory gearbox, as gbd.arch.parts gives a design's.
%   P = gbd.agb.parts(B, in) for a gbd.agb.run result B and the inputs in of its design
%   (res.R.in) has the fields meshes, shafts and bearings, struct arrays whose elements have the
%   fields of those of gbd.arch.parts, so that gbd.arch.parts(res, 'all') puts them behind the
%   parts of the reducer. Without a box (B [] or found false) all three are 0x0 [].
%
%   Each part carries the values the box was sized with; the calculators give its results again:
%     meshes     gear 1 is the gear nearer to the take-off, which can be the larger one; T1 its
%                torque and K_st the static torque of a jammed accessory over it; f and f_st the
%                rating factors of gbd.agb.mesh; b the width both gears share (a gear another
%                mesh made wider stays as it is); ref.g, r, rs and rf the stored geometry and
%                ratings, rf that of 1.5 times the torque without end
%     shafts     of its load cases (gbd.agb.sizeTrain) the one that sets the diameter; F_r the
%                largest force of one of its meshes, the others outside the one-load model (their
%                bending moments are in M_alt and M_lim); crit one disc midway, m_d = sum(m_k 16
%                x_k^2 (L - x_k)^2/L^4), which gives the critical speed of all its gears again; it
%                is not the mass of a part. A shaft of the reducer that carries the drive gears is
%                a part of the reducer and not listed here
%     bearings   type 'roller' or 'ball', P0 [N] the static load, for a ball bearing [radial
%                axial]; ref the bearing of gbd.agb.bearings with C_req = C, the rating of the
%                bearing chosen
%   Keys: 'agb_mesh_<shaft driven>', 'agb_<shaft>', 'agb_<shaft>_1' (next to the reducer) and
%   '_2'; entries agb.gears and agb.shafts of B.trace; labels from data/strings/calc.csv.

P = struct('meshes', [], 'shafts', [], 'bearings', []);
if isempty(B) || ~B.found
    return
end
say = @gbd.calc.shared.say;
names = arrayfun(@(w) gbd.agb.shaftName(B, w), B.W.shafts, 'UniformOutput', false);
keys = arrayfun(@(w) ['agb_' regexprep(w.name, '\W', '_')], B.W.shafts, 'UniformOutput', false);

whole = in;                             % an accessory turns with its full torque all its life
whole.origin.mission = 'continuous';
for x = B.meshes
    s = x.s;
    e = head(['agb_mesh_' keys{x.shafts(2)}(5:end)], 'agb.gears', say('calc_part_agb_mesh', ...
        names{x.shafts(1)}, names{x.shafts(2)}, sprintf('%d/%d', s.g.z1, s.g.z2)));
    [e.z1, e.z2, e.mn, e.beta, e.alpha_n, e.b, e.internal] = deal(s.g.z1, s.g.z2, s.g.mn, 0, in.alpha_n, s.b, false);
    [e.T1, e.n1, e.f, e.f_st, e.K_st] = deal(s.T(1), x.n, s.f, s.fs, s.T(3) / s.T(1));
    e.life = gbd.arch.stage.gearLife(whole, [x.n, x.n * s.g.z1 / s.g.z2], {'case', 'case'});
    [e.SH_min, e.SF_min, e.v_max] = deal(in.SH_min, in.SF_min, gbd.audit.limit('pitch_line_spur', 'N'));
    [e.SH_min_st, e.SF_min_st] = deal(1);       % a jammed accessory: case 3 of gbd.agb.mesh
    e.in = in;
    e.ref = struct('g', s.g, 'r', s.r, 'rs', s.rs, 'rf', s.rf);
    P.meshes = [P.meshes, e];
end

for j = find([B.shafts.own])
    w = B.W.shafts(j);
    s = B.shafts(j).s;
    label = say('calc_part_agb_shaft', names{j});
    if w.acc > 0 && ~strcmp(w.name, 'drive')
        label = say('calc_part_agb_acc', names{j});
    end
    e = head(keys{j}, 'agb.shafts', label);
    [e.d_o, e.d_i, e.T, e.M_alt, e.F_a] = deal(s.sh.d_o, s.sh.d_i, s.T, s.M, s.F_a);
    [e.T_lim, e.M_lim, e.F_a_lim, e.n] = deal(s.T_lim, s.M_lim, s.F_a_lim, s.n);
    touching = B.meshes(any(vertcat(B.meshes.shafts) == j, 2));
    e.F_r = max([0, arrayfun(@(m) hypot(m.s.r.Ft, m.s.r.Fr), touching)]);
    d = s.discs;
    m_d = sum([d.m] .* 16 .* [d.x].^2 .* (s.L - [d.x]).^2 / s.L^4);
    e.crit = struct('model', 'simply_supported', 'L', s.L, 'm_d', m_d, 'a', [], 'x', s.L / 2);
    e.in = in;
    e.ref = struct('sh', s.sh, 'n_cr', s.n_cr, 'n_lim', in.ncr_margin * in.n_cont_max * s.n);
    P.shafts = [P.shafts, e];
    for k = 1:2
        b = B.shafts(j).b.brg(k);
        e = head(sprintf('%s_%d', keys{j}, k), 'agb.shafts', ...
            say(sprintf('calc_part_agb_bearing_%d', k), names{j}, b.designation));
        axial = abs([s.Fa, s.Fa0]) * b.locating;
        e.type = 'ball';
        e.P0 = [s.Fr0(k), axial(2)];
        e.psi = 0;
        if strcmp(b.type, 'cyl_roller')
            e.type = 'roller';
            e.P0 = s.Fr0(k);
            e.psi = b.psi;
        end
        [e.F, e.n, e.d, e.in] = deal([1, b.Fr, b.Fa], s.n, b.d, in);
        e.ref = b;
        e.ref.C_req = b.C;
        P.bearings = [P.bearings, e];
    end
end
end

function e = head(key, entry, label)
% The fields every part has first.
e = struct('key', key, 'entry', entry, 'tag', '', 'label_tr', label{1}, 'label_en', label{2});
end
