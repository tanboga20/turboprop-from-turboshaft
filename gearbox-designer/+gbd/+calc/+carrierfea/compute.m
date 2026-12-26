function out = compute(in)
%COMPUTE The planet carrier tool: how far a carrier under torque tilts the planet pins, by
%   beams and by finite elements, and what the tilt costs the load distribution of the teeth.
%   out = gbd.calc.carrierfea.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.carrierfea.spec.
%
%   The carrier drives the output: plate B sits on the output shaft; plate A, on the side of
%   the sun's shaft, is carried by the pins and the posts only. The two meshes of a planet
%   push its pin in the same tangential direction, F = 2 F_t K_γ with F_t = 1000 T/(2 N a).
%   The pin tilts because plate A runs ahead of plate B: tilt is the tangential displacement
%   of the pin axis over the face width [µm], from the beams between rigid plates
%   (carrierBeams) and from the finite elements (carrierFea, PDE Toolbox), the latter with
%   two meshes, of the element 1.4 h and h, and once more without the posts.
%
%   Along the line of action the tilt is f = tilt cos α_n (unshifted spur teeth). At the
%   load the sizing rates the teeth with, F_m = F_t K_A K_γ K_v, it is f_m = f K_A K_v, the
%   helix correction that cancels it. What the correction C_Hβ given leaves, |f_m − C_Hβ|,
%   is the misalignment of the face load factor of the carrier alone by ISO 6336-1 Method C,
%   q = |f_m − C_Hβ| c_γβ/(2 F_m/b),
%     K_Hβ,t = 1 + q for q < 1, else sqrt(4 q),
%   for the sun–planet and the planet–ring mesh (c_γβ: gbd.calc.shared.meshStiffness).
%   Without a correction f_m and F_m grow alike, so it hardly depends on the load (c_γβ falls
%   below 100 N per mm of face width). The sizing's K_Hβ also carries manufacturing errors
%   and the twist of the sun; the page therefore gives the share of its allowance K_Hβ − 1
%   that the carrier alone uses.
%
%   Posts: an empty size takes the room between the planets,
%   w_p = 2 a sin(π/N) − d_ap − 2c and t_p = m (z_p − 2) − 2c (between the tip circles of
%   sun and ring; the outer side is an arc about the axis, so the corners keep c too, and
%   the width ends where the arc meets the inner side). Posts that do not fit, or are thinner
%   than 5 mm, are left out, and a finding says so.
%   A correction fits one load only. At the part x of the rated load the pin tilts by x f_m, and
%   d = C_Hβ − x f_m is left the other way round. With s = d c_γβ/(2 F_m/b) the end of the tooth then carries (x + s) F_m/b,
%   or 2 √(s x) F_m/b where the tooth does not touch over its whole width (s > x). The teeth are rated for
%   K_Hβ F_m/b, so the greatest of these loads over x is a share of that. With the whole correction it
%   comes at half the load; a smaller correction leaves some tilt at the rated load and takes from it.
%   Flexible pins (gbd.calc.housingfea.flexPin) stand in plate B only. The slope of their seats comes from the finite
%   elements, what core and sleeve give back is an input (back_mrad); the tilt is what is left. The beams
%   then stand for the hand calculation, whose plate slope is the one given back.
%   Checks: post_fit (the room for the posts), mesh_convergence (the tilt of the two meshes
%   at most 3 % apart, the finer one with at least 1.2 times the nodes), tilt_share (the
%   share of the allowance, at most 100 %), part_load (the
%   greatest load at the end of the tooth below the load that the correction fits, at most 100 % of what the rating allows). A geometry that cannot be modelled (a hub that
%   meets the pin, a pin at the plate's edge) gives a warning on its field and checks that
%   are not evaluated; without the PDE Toolbox the beam rows stay and the checks name the
%   toolbox. The headline is the tilt by finite elements. The summary says whether the carrier
%   is stiff enough, the tilt, the load at the edge of the tooth over the average with its
%   limit, and the helix correction. The last finite element result is kept: a new torque or
%   load factor only scales it.
%   Every text comes from data/strings/carrierfea.csv.

LIMIT = 3;                  % % between the two meshes (assumption of the app, see the scope)
THIN = 5;                   % mm, a thinner post is none (assumption of the app)

S = gbd.calc.carrierfea.spec();
[warnings, bad] = gbd.calc.shared.checkInputs(in, S);
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
% the inputs used: each invalid one at its default, what rests on it not evaluated
p = gbd.calc.defaults(S);
for d = S.inputs
    if isfield(in, d.id) && ~any(strcmp(bad, d.id))
        p.(d.id) = in.(d.id);
    end
end
TEETH = {'zs', 'zp', 'Np', 'm_mm'};
ROOM = [TEETH, {'post_w_mm', 'post_t_mm', 'clear_mm'}];
MODEL = [ROOM, {'b_mm', 'dpin_mm', 'dbore_mm', 'tA_mm', 'tB_mm', 'gap_mm', 'Dc_mm', 'dA_mm', ...
    'dB_mm', 'dHi_mm', 'dHo_mm', 'dboss_mm', 'seat_mm', 'back_mrad', 'T_Nm', 'Kgam', 'E_MPa', 'nu'}];
SHARE = [MODEL, {'alphan_deg', 'KA', 'Kv', 'KHb', 'corr_um', 'Hmax_mm'}];
why = @(ids) inputReason(bad, ids, label);

% ---------------------------------------------------------------- the carrier
[N, m] = deal(p.Np, p.m_mm);
a = m * (p.zs + p.zp) / 2;
F_t = 1000 * p.T_Nm / (2 * N * a);
F = 2 * F_t * p.Kgam;
half = a * sin(pi / N);                         % half the distance of two planet centres
room = [2 * half - m * (p.zp + 2) - 2 * p.clear_mm, m * (p.zp - 2) - 2 * p.clear_mm];
size_p = room;
given = {p.post_w_mm, p.post_t_mm};
for k = 1:2
    if ~isempty(given{k})
        size_p(k) = given{k};
    end
end
ids = {'post_w_mm', 'post_t_mm'};
asked = all(size_p ~= 0 | cellfun(@isempty, given));    % 0 entered: a carrier without posts
fit = [max(room(1), 0), 0];                     % the value and the limit of the check
fault = '';
if asked
    [least, k] = min(size_p);
    over = find(size_p > room + 1e-9, 1);
    fit = [room(1), size_p(1)];
    if least < THIN
        fault = 'thin';
        fit = [least, THIN];
        if isempty(given{k})
            fault = 'no_room';
        end
    elseif ~isempty(over)
        fault = 'wide';
        k = over;
        fit = [room(k), size_p(k)];
    end
end
posts = asked && isempty(fault);
if posts
    size_p(1) = min(size_p(1), sqrt(8 * a * size_p(2)));    % where the arc meets the inner side
else
    size_p = [0, 0];
end
if isempty(why(ROOM))
    switch fault
        case 'no_room'
            warnings(end + 1) = warnOf('carrierfea_no_room', 'Np', {room(k), THIN}, {label.Np, label.clear_mm});
        case 'thin'
            warnings(end + 1) = warnOf('carrierfea_thin', ids{k}, {given{k}, THIN}, {label.(ids{k}), THIN});
        case 'wide'
            warnings(end + 1) = warnOf('carrierfea_wide', ids{k}, {given{k}, room(k)}, ...
                {label.(ids{k}), below(max(room(k), 0)), label.clear_mm});
    end
end

c = struct('N', N, 'a', a, 'd_pin', p.dpin_mm, 'd_bore', p.dbore_mm, 't_A', p.tA_mm, 't_B', p.tB_mm, ...
    'gap', p.gap_mm, 'b', p.b_mm, 'R_c', p.Dc_mm / 2, 'r_A', p.dA_mm / 2, 'r_B', p.dB_mm / 2, ...
    'post_w', size_p(1), 'post_t', size_p(2), 'F', F, 'E', p.E_MPa, 'nu', p.nu, 'boss', 0, 'seat', 0, 'hold', []);
flex = ~isempty(p.dboss_mm) && p.dboss_mm > 0;
if flex
    [c.boss, c.seat] = deal(p.dboss_mm, p.tB_mm);
    if ~isempty(p.seat_mm)
        c.seat = max(p.seat_mm, p.tB_mm);
    end
end
if ~isempty(p.dHi_mm) && ~isempty(p.dHo_mm) && p.dHo_mm > p.dHi_mm
    c.hold = [p.dHi_mm, p.dHo_mm] / 2;
end
whyModel = why(MODEL);
if isempty(whyModel)
    % a carrier that can be built: the pin whole, inside the plates and off its neighbour;
    % an edge of 2 % of a is the least that is modelled
    edge = 0.02 * a;
    r = p.dpin_mm / 2;
    rules = {   % broken or not, the field, the warning, the numbers of its message and of its action
        2 * r > m * (p.zp - 2.5), 'dpin_mm', 'carrierfea_pin_size', {2 * r, m * (p.zp - 2.5)}, ...
            {label.dpin_mm, below(m * (p.zp - 2.5))}
        r + edge > half, 'Np', 'carrierfea_pins_touch', {2 * r, 2 * half}, ...
            {label.Np, label.dpin_mm, below(2 * (half - edge))}
        p.dbore_mm > 0.9 * p.dpin_mm, 'dbore_mm', 'carrierfea_bore', {p.dbore_mm, p.dpin_mm}, ...
            {label.dbore_mm, below(0.9 * p.dpin_mm)}
        c.r_A + edge > a - r, 'dA_mm', 'carrierfea_hub', {label.dA_mm, p.dA_mm, 2 * (a - r)}, ...
            {label.dA_mm, below(2 * (a - r - edge)), label.dpin_mm}
        c.r_B + edge > a - r, 'dB_mm', 'carrierfea_hub', {label.dB_mm, p.dB_mm, 2 * (a - r)}, ...
            {label.dB_mm, below(2 * (a - r - edge)), label.dpin_mm}
        c.R_c < a + r + edge, 'Dc_mm', 'carrierfea_rim', {p.Dc_mm, 2 * (a + r)}, ...
            {label.Dc_mm, above(2 * (a + r + edge))}};
    k = find([rules{:, 1}], 1);
    if ~isempty(k)
        warnings(end + 1) = warnOf(rules{k, 3}, rules{k, 2}, rules{k, 4}, rules{k, 5});
        whyModel = say('carrierfea_reason_geometry', label.(rules{k, 2}));
    end
end

% ---------------------------------------------------------------- the two methods
[B, B0, R] = deal([]);
whyFea = whyModel;
[h_auto, h_least] = elementSize(c);
h = p.Hmax_mm;
if isempty(h)
    h = h_auto;
end
if isempty(whyModel)
    if flex
        z = linspace(0, c.seat, 101);
        B = struct('tilt_um', p.back_mrad * p.b_mm, 'z_mm', z, 'ut_um', p.back_mrad * (c.seat - z));
    else
        B = gbd.calc.carrierfea.carrierBeams(c);
        B0 = gbd.calc.carrierfea.carrierBeams(without(c));
    end
    whyFea = why({'Hmax_mm'});
end
if isempty(whyFea) && h < h_least
    warnings(end + 1) = gbd.calc.warn('carrierfea_fine', 'Hmax_mm', 'info', ...
        say('carrierfea_fine_msg', h, above(h_least)), say('carrierfea_fine_action', label.Hmax_mm, above(h_least)));
    h = h_least;
end
if isempty(whyFea)
    t = gbd.calc.shared.toolbox('pde');
    if ~t.ok
        whyFea = {t.reason_tr, t.reason_en};
        warnings(end + 1) = gbd.calc.warn('carrierfea_toolbox', '', 'info', whyFea, say('carrierfea_toolbox_action'));
    end
end
if isempty(whyFea)
    R = solved(c, h);
    if isempty(R)
        whyFea = say('carrierfea_reason_mesh');
        warnings(end + 1) = warnOf('carrierfea_mesh', 'Hmax_mm', {h}, {label.Hmax_mm, h_auto});
    end
end

% ---------------------------------------------------------------- what the tilt does to the teeth
[tilt, change, share, part] = deal(NaN);
if ~isempty(R)
    tilt = R.fine.tilt_um;
    if flex
        tilt = abs(tilt - B.tilt_um);
    end
    change = 100 * abs(R.fine.tilt_um - R.coarse.tilt_um) / R.fine.tilt_um;
end
E = struct('f', tilt * cosd(p.alphan_deg), 'fm', NaN, 'K', [NaN NaN]);
E.fm = E.f * p.KA * p.Kv;
F_m = F_t * p.KA * p.Kgam * p.Kv;
if isempty(why(SHARE))
    pairs = {gear_geometry(min(p.zs, p.zp), max(p.zs, p.zp), m, 0, p.b_mm, false, p.alphan_deg), ...
        gear_geometry(p.zp, p.zs + 2 * p.zp, m, 0, p.b_mm, true, p.alphan_deg)};
    for k = 1:2
        g = pairs{k};
        if isreal(g.eps_alpha) && g.eps_alpha > 0
            s = gbd.calc.shared.meshStiffness(g, F_t * p.KA * p.Kgam / p.b_mm);
            per_um = s.c_gb / (2 * F_m / p.b_mm);
            q = abs(E.fm - p.corr_um) * per_um;
            x = linspace(0, min(1, p.corr_um / E.fm), 201);
            left = (p.corr_um - x * E.fm) * per_um;
            line = x + left;
            line(left > x) = 2 * sqrt(left(left > x) .* x(left > x));
            part = max(part, 100 * max(line) / p.KHb);
            E.K(k) = 1 + q;
            if q >= 1
                E.K(k) = sqrt(4 * q);
            end
        end
    end
    share = 100 * (max(E.K) - 1) / (p.KHb - 1);
end

% ---------------------------------------------------------------- checks
limit = @gbd.calc.shared.limitCheck;
checks = gbd.calc.check();
checks(end + 1) = limit('post_fit', say('carrierfea_check_post_fit'), pick(isempty(why(ROOM)), fit(1)), fit(2), ...
    'mm', 'min', why(ROOM));
checks(end + 1) = limit('mesh_convergence', say('carrierfea_check_mesh_convergence'), change, LIMIT, ...
    '%', 'max', whyFea);
if ~isempty(R) && R.fine.nodes < 1.2 * R.coarse.nodes
    % elements larger than the parts leave the mesh as it is: two like meshes agree always
    checks(end) = gbd.calc.check('mesh_convergence', say('carrierfea_check_mesh_convergence'), 'finding', change, ...
        LIMIT, '%', say('carrierfea_reason_same_mesh', R.coarse.nodes, R.fine.nodes));
end
whyShare = why(SHARE);
if isempty(whyShare)
    whyShare = whyFea;
end
checks(end + 1) = limit('tilt_share', say('carrierfea_check_tilt_share'), pick(isempty(whyShare), share), ...
    100, '%', 'max', whyShare);
checks(end + 1) = limit('part_load', say('carrierfea_check_part_load'), pick(isempty(whyShare), part), ...
    100, '%', 'max', whyShare);
if strcmp(checks(4).state, 'finding')
    warnings(end + 1) = warnOf('carrierfea_part', 'corr_um', {short(p.corr_um, 2), gbd.calc.shared.short(part, 100)}, ...
        {label.corr_um, label.tA_mm, label.tB_mm});
end
if strcmp(checks(2).state, 'finding')
    warnings(end + 1) = warnOf('carrierfea_convergence', 'Hmax_mm', ...
        {1.4 * h, h, short(change, 2), R.coarse.nodes, R.fine.nodes, LIMIT}, ...
        {label.Hmax_mm, short(max(min(h / 1.4, h_auto), h_least), 2)});
end
if strcmp(checks(3).state, 'finding')
    key = 'carrierfea_share_action';
    if ~posts
        key = 'carrierfea_share_no_posts_action';
    end
    warnings(end + 1) = gbd.calc.warn('carrierfea_share', 'corr_um', 'warning', ...
        say('carrierfea_share_msg', gbd.calc.shared.short(max(E.K), p.KHb), gbd.calc.shared.short(share, 100), p.KHb), ...
        say(key, label.corr_um, short(E.fm, 2)));
end

% ---------------------------------------------------------------- rows
rows = gbd.calc.row();
% The method of each result: 'GearboxDesigner' stands for a method of the app itself, which
% the sources panel (carrierfea_sources_k) says in full.
own = 'GearboxDesigner';
fea = ['PDE Toolbox; ' own];
iso = 'ISO 6336-1:2019, 7.5';
if isempty(why(TEETH))
    rows(end + 1) = row('a', 'a', a, 'mm', '–');
end
if isempty(why(ROOM)) && posts
    rows = [rows, row('post_w', 'w_{p}', size_p(1), 'mm', own), ...
        row('post_t', 't_{p}', size_p(2), 'mm', own)];
end
if isempty(why([TEETH, {'T_Nm', 'Kgam'}]))
    rows(end + 1) = row('F', 'F', F, 'N', own);
end
if ~isempty(R)
    rows = [rows, row('tilt', '\delta', tilt, 'µm', fea)];
    if flex
        rows = [rows, row('seat', '\delta_{B}', R.fine.tilt_um, 'µm', fea), ...
            row('back', '\delta_{p}', B.tilt_um, 'µm', 'gbd.calc.housingfea.flexPin')];
    elseif posts
        rows(end + 1) = row('tilt_no_posts', '\delta_{0}', R.none.tilt_um, 'µm', fea);
    end
end
if ~isempty(B) && ~flex
    rows(end + 1) = row('tilt_beams', '\delta_{b}', B.tilt_um, 'µm', own);
    if posts
        rows(end + 1) = row('tilt_beams_no_posts', '\delta_{b,0}', B0.tilt_um, 'µm', own);
    end
end
if ~isempty(R)
    rows = [rows, row('ratio', '\delta/\delta_{b}', R.fine.tilt_um / B.tilt_um, '–', fea), ...
        row('windup', '\varphi', R.fine.windup_deg, '°', fea)];
    if isempty(why({'alphan_deg'}))
        rows(end + 1) = row('f', 'f', E.f, 'µm', own);
    end
    if isempty(why({'alphan_deg', 'KA', 'Kv'}))
        rows(end + 1) = row('fm', 'f_{m}', E.fm, 'µm', iso);
    end
    if isempty(whyShare)
        rows = [rows, row('KHbt_sp', 'K_{H\beta,t,sp}', E.K(1), '–', iso)];
        if ~isnan(E.K(2))
            rows = [rows, row('KHbt_pr', 'K_{H\beta,t,pr}', E.K(2), '–', iso)];
        end
        rows = [rows, row('share', '(K_{H\beta,t} - 1)/(K_{H\beta} - 1)', share, '%', iso)];
    end
    rows = [rows, row('h', 'h', h, 'mm', 'PDE Toolbox'), row('nodes', 'n', R.fine.nodes, '–', 'PDE Toolbox'), ...
        row('change', '\Delta\delta', change, '%', 'PDE Toolbox')];
end

% ---------------------------------------------------------------- headline, summary, drawings
out.headline = gbd.calc.shared.headline(say('carrierfea_headline'), tilt, 'µm', checks);
if ~isempty(R) && isempty(whyShare)
    word = 'good';
    if strcmp(checks(3).state, 'finding')
        word = 'bad';
    elseif strcmp(checks(2).state, 'finding')
        word = 'mesh';
    end
    key = 'carrierfea_summary';
    if p.corr_um == 0
        key = 'carrierfea_summary_plain';
    end
    t = strcat(say(['carrierfea_summary_' word]), {' '}, say(key, short(tilt, 2), ...
        gbd.calc.shared.short(max(E.K), p.KHb), p.KHb, short(E.fm, 2)));
    if ~isempty(fault)
        t = strcat(t, {' '}, say('carrierfea_summary_no_posts'));
    end
elseif ~isempty(R)
    t = say('carrierfea_summary_tilt', short(tilt, 2), whyShare);
elseif ~isempty(B)
    t = say('carrierfea_summary_beams', short(B.tilt_um, 2), whyFea);
else
    t = say('carrierfea_summary_none', whyFea);
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = false;                          % the torque is above zero
if ~isempty(R)
    out.figures = {@(ax, lang) drawSector(ax, lang, R.fine.surface), ...
        @(ax, lang) drawAxis(ax, lang, B, R, posts, flex)};
    out.data = @() ownData(R);
elseif ~isempty(B)
    out.figures = {@(ax, lang) drawAxis(ax, lang, B, [], posts, flex)};
end
end

% ---------------------------------------------------------------- the finite elements

function r = solved(c, h)
% The finite element results of the carrier c: coarse and fine (elements of 1.4 h and h) and
% none, the fine one without posts; [] when a mesh cannot be made or solved. The model is
% linear: it is solved for a unit force and scaled, and the last results are kept, so that
% only a change of the carrier or of the mesh is solved again.
persistent last kept
F = c.F;
c.F = 1000;                                     % N
key = {c, h};
if isempty(kept) || ~isequal(last, key)
    try
        n = 2 + (c.post_w > 0);
        gbd.calc.shared.pace(1, n);
        r = struct('coarse', gbd.calc.carrierfea.carrierFea(c, 1.4 * h), 'fine', [], 'none', []);
        gbd.calc.shared.pace(2, n);
        r.fine = gbd.calc.carrierfea.carrierFea(c, h);
        r.none = r.fine;
        if c.post_w > 0 && ~(isfield(c, 'boss') && c.boss > 0)
            gbd.calc.shared.pace(3, n);
            r.none = gbd.calc.carrierfea.carrierFea(without(c), h);
        end
    catch err
        if strcmp(err.identifier, 'gbd:stopped')
            rethrow(err);
        end
        r = [];
        return
    end
    last = key;
    kept = r;
end
r = structfun(@(x) scaled(x, F / c.F), kept, 'UniformOutput', false);
end

function r = scaled(r, k)
% The result r of gbd.calc.carrierfea.carrierFea at k times its force.
for f = {'tilt_um', 'windup_deg', 'torque', 'reaction', 'ut_um'}
    r.(f{1}) = k * r.(f{1});
end
r.surface.U = k * r.surface.U;
r.surface.ut_um = k * r.surface.ut_um;
end

function c = without(c)
% The carrier without its posts.
[c.post_w, c.post_t] = deal(0);
end

function [h, least] = elementSize(c)
% The largest element the tool takes for the carrier c, and the least it accepts [mm]
% (assumptions of the app: with 1/18 of the radius the carriers tried meet the convergence
% limit in seconds, below 1/25 a run takes minutes).
h = c.R_c / 18;
least = c.R_c / 25;
end

% ---------------------------------------------------------------- texts and values

function r = row(id, symbol, value, unit, source)
% A result row: its label and method are the rows carrierfea_row_<id> and carrierfea_m_<id>.
r = gbd.calc.row(id, say(['carrierfea_row_' id]), symbol, value, unit, say(['carrierfea_m_' id]), source);
end

function w = warnOf(code, field, msgArgs, actionArgs)
% The warning code on field: its message <code>_msg and action <code>_action.
w = gbd.calc.warn(code, field, 'warning', say([code '_msg'], msgArgs{:}), say([code '_action'], actionArgs{:}));
end

function why = inputReason(bad, ids, label)
% The reason {tr, en} of a result that needs the inputs ids, naming those at fault; {} when
% none is.
hit = ids(ismember(ids, bad));
why = {};
if isempty(hit)
    return
end
tr = strjoin(cellfun(@(id) label.(id){1}, hit, 'UniformOutput', false), ', ');
en = strjoin(cellfun(@(id) label.(id){2}, hit, 'UniformOutput', false), ', ');
why = say('carrierfea_reason_inputs', {tr, en});
end

function x = pick(tf, x)
% x, or NaN when it does not hold.
if ~tf
    x = NaN;
end
end

function t = below(x)
% An upper limit to enter, in both languages: three significant digits, rounded down.
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', 'down'), gbd.ui.fmt(x, 'en', 'Significant', 3, 'Round', 'down')};
end

function t = above(x)
% A lower limit to enter, in both languages: three significant digits, rounded up.
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', 'up'), gbd.ui.fmt(x, 'en', 'Significant', 3, 'Round', 'up')};
end

function t = short(x, n)
% A result in words, in both languages: n significant digits, the integer part in full.
n = max(n, floor(log10(max(abs(x), 1))) + 1);
t = {gbd.ui.fmt(x, 'tr', 'Significant', n), gbd.ui.fmt(x, 'en', 'Significant', n)};
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
