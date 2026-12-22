function [s, why] = parallelSize(z1, z2, T, n, in, tooth, a_min)
%PARALLELSIZE Smallest module a parallel (external) stage passes with.
%   s = gbd.arch.stage.parallelSize(z1, z2, T, n, in, tooth)
%   [s, why] = gbd.arch.stage.parallelSize(...)
%   s = gbd.arch.stage.parallelSize(z1, z2, T, n, in, tooth, a_min)
%
%   z1 and z2 are the tooth counts of the pinion and the gear, T [N·m] and n [rpm] the
%   torque and speed of the pinion, in the legacy-form inputs (gbd.arch.baseInputs) and
%   tooth 'helical' (helix angle 15 deg, rgb_inputs.beta1) or 'spur' (0 deg), the helix
%   angle given by gbd.arch.stage.helixAngle. The stage
%   is sized by legacy size_stage1 on a copy of in with T_PT = T, n_PT = n and that helix
%   angle: the first module of in.modules at which both gears meet SH_min and SF_min at
%   T and in the static check at K_over T, with the face width ceil(psi1 d1).
%   s is the size_stage1 output (mn, b, g, r, rs); [] when no module passes.
%   why is [] when a module passes; otherwise it says why none does, for the message of
%   a run without a valid design (gbd.arch.select.causes): a struct with cause 'gears'
%   and reading, the rating check nearest to its minimum (gbd.arch.select.reading: S_H,
%   S_F,1, S_F,2 and the same of the static check, ',st', the names of the stage entry)
%   at the module where it comes nearest, the modules tried again as size_stage1 tries
%   them (size_stage1.m:15-29).
%   a_min (optional; NaN or left out: none) is the smallest centre distance the stage must
%   reach [mm], the minimum axis offset offset_min_mm of an architecture whose offset is
%   the centre distance (M0, the first stage of M1): the stage is then sized from the
%   first module of the list whose centre distance a = m_n (z1 + z2)/(2 cos beta) reaches
%   it, m_n >= 2 a_min cos(beta)/(z1 + z2) (gbd.arch.stage.offsetModules), so that a
%   heavier module than the smallest
%   passing one gives the offset. When no module from there on passes (none of the list
%   reaches a_min, or none of those that do passes the ratings), the stage is sized as
%   without a_min: the selection's offset limit then removes its design, and its message
%   names the largest offset reached (gbd.arch.select.emptyMessage).
%   Error gbd:arch:tooth for any other tooth (gbd.arch.stage.helixAngle).

in.beta1 = gbd.arch.stage.helixAngle(tooth);
in.T_PT = T;
in.n_PT = n;
s = [];
if nargin > 6 && ~isnan(a_min)
    up = in;
    up.modules = gbd.arch.stage.offsetModules(z1, z2, in.beta1, in.modules, a_min);
    if ~isempty(up.modules)
        s = size_stage1(z1, z2, up);
    end
end
if isempty(s)
    s = size_stage1(z1, z2, in);
end
why = [];
if isempty(s) && nargout > 1
    why = struct('cause', 'gears', 'reading', nearest(z1, z2, in));
end
end

function r = nearest(z1, z2, in)
% The rating check of the stage nearest to its minimum at the module where it comes
% nearest, the modules sized as size_stage1 sizes them.
fs = in.f;
fs.ZNT = in.ZNT_static;
fs.YNT = in.YNT_static;
R = cell(1, numel(in.modules));
for k = 1:numel(in.modules)
    mn = in.modules(k);
    d1 = z1 * mn / cos(deg2rad(in.beta1));
    g = gear_geometry(z1, z2, mn, in.beta1, ceil(in.psi1 * d1), false, in.alpha_n);
    x = iso6336_lite(g, in.T_PT, in.n_PT, in.f);
    xs = iso6336_lite(g, in.K_over * in.T_PT, in.n_PT, fs);
    R{k} = gbd.arch.select.reading({
        'S_H',       x.S_H,    '>=', in.SH_min, '–'
        'S_F,1',     x.S_F1,   '>=', in.SF_min, '–'
        'S_F,2',     x.S_F2,   '>=', in.SF_min, '–'
        'S_H,st',    xs.S_H,   '>=', in.SH_min, '–'
        'S_F,1,st',  xs.S_F1,  '>=', in.SF_min, '–'
        'S_F,2,st',  xs.S_F2,  '>=', in.SF_min, '–'});
end
R = [R{:}];
[~, k] = max([R.margin]);
r = R(k);
end
