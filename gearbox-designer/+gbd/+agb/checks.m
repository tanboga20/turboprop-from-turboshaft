function c = checks(B, in)
%CHECKS What an accessory gearbox is checked for, one row each, in words.
%   c = gbd.agb.checks(B, in) for the result B of gbd.agb.run and the inputs of the design in
%   is a struct array with id, name_tr, name_en (what should be so), value, limit, unit, state
%   ('pass', 'fail', 'not_evaluated' or, for what is only said, 'info') and text_tr, text_en (the
%   value beside its limit, with more than three digits where three would make them look
%   alike). Of many gears, shafts or pads the one closest to its limit counts.

c = struct('id', {}, 'name_tr', {}, 'name_en', {}, 'value', {}, 'limit', {}, 'unit', {}, 'state', {}, ...
    'text_tr', {}, 'text_en', {});
A = B.duties;
r = gbd.agb.rules();
M = B.meshes;
own = B.shafts([B.shafts.own]);
get = @(f) arrayfun(f, M);

% speeds: the largest difference from the speed asked for, as a share of the window
n = arrayfun(@(k) B.W.shafts(find([B.W.shafts.acc] == k, 1)).n, 1:numel(A));
off = abs(n ./ [A.n] - 1) * 100;
[~, k] = max(off ./ ([A.n_hi] ./ [A.n] - 1));
add('speed', off(k), 100 * (A(k).n_hi / A(k).n - 1), '%', all(n >= [A.n_lo] - 1e-6 & n <= [A.n_hi] + 1e-6), true);
if ~isempty(M)
    add('pitting', min(get(@(e) e.s.r.S_H)), in.SH_min, '–', [], false);
    add('root', min(get(@(e) min(e.s.r.S_F1, e.s.r.S_F2))), in.SF_min, '–', [], false);
    add('endless', min(get(@(e) min([e.s.rf.S_H, e.s.rf.S_F1, e.s.rf.S_F2]))), 1, '–', [], false);
    add('jam', min(get(@(e) min([e.s.rs.S_H, e.s.rs.S_F1, e.s.rs.S_F2]))), 1, '–', [], false);
    add('pitch_speed', max(get(@(e) e.v)), gbd.audit.limit('pitch_line_spur', 'N'), 'm/s', [], true);
end
k = find(~[A.starter]);
if ~isempty(k)                              % a neck may not break in service
    k3 = arrayfun(@(a) a.q.neck.T_lo / (1.5 * a.T), A(k));
    [~, i] = min(k3);
    a = A(k(i));
    add('neck', a.q.neck.T_lo, 1.5 * a.T, 'N·m', [], false);
end
if ~isempty(own)
    add('shaft', min(arrayfun(@(s) s.s.sh.n_f, own)), in.nf_min, '–', [], false);
    [~, i] = min(arrayfun(@(s) s.s.n_cr / s.s.n, own));
    add('critical', own(i).s.n_cr, in.ncr_margin * in.n_cont_max * own(i).s.n, 'rpm', [], false);
    life = min(arrayfun(@(s) min([s.b.brg.life]), own));
    if isfinite(life)                       % a starter alone loads no bearing for long
        add('life', life, in.L10_req, 'h', [], false);
    end
    brg = arrayfun(@(s) reshape(s.b.brg, 1, []), own, 'UniformOutput', false);
    brg = [brg{:}];
    roller = strcmp({brg.type}, 'cyl_roller');
    if any(roller)
        add('tilt', 1000 * max([brg(roller).tilt]), 1000 * gbd.agb.brgRun(in).tilt_max, 'mrad', [], true);
    end
end
S = [B.pads.S];
if any(isnan(S))
    add('studs', NaN, r.stud_safety, '–', [], false);
    if any(~isnan(S))
        add('studs_known', min(S), r.stud_safety, '–', [], false);
    end
else
    add('studs', min(S), r.stud_safety, '–', [], false);
end
add('mount', B.mount.S, B.mount.S_min, '–', [], false);
add('boss', B.mount.S_boss, 1, '–', [], false);
if strcmp(B.mount.pins.state, 'carry')      % the dowel pins hold the box, not friction
    p = B.mount.pins.load;
    add('pins', p.S, p.S_min, '–', [], false);
    add('pins_crash', p.S_c, p.S_c_min, '–', [], false);
else
    add('slip', B.mount.slip.S, B.mount.slip.S_min, '–', [], false);
    add('cut', B.mount.slip.S_cut, B.mount.slip.S_cut_min, '–', [], false);
    if strcmp(B.mount.pins.state, 'none')
        add('pins_room', 0, 2, '–', false, false);
    end
end
add('seal', max([B.seals.v]), r.seal_face_speed, 'm/s', [], true);
for x = B.coupling.checks(~[B.coupling.checks.pass])
    add('reducer', x.value, x.limit, '–', false, false);
end
if B.coupling.ok
    add('reducer', 1, 1, '–', true, false);
end

    function add(id, value, limit, unit, pass, most)
        % One row; pass [] compares the value with its limit, most for a largest value.
        if isempty(pass)
            pass = value >= limit;
            if most
                pass = value <= limit;
            end
        end
        state = 'fail';
        if isnan(value)
            state = 'not_evaluated';
        elseif pass
            state = 'pass';
        end
        name = gbd.calc.shared.say(['agb_check_' id]);
        if strcmp(id, 'reducer')
            text = gbd.calc.shared.say('agb_reducer_holds');
            if ~pass
                text = gbd.agb.reducerText(B.coupling.checks(find(~[B.coupling.checks.pass], 1)));
            end
        elseif isnan(value)
            text = gbd.calc.shared.say(['agb_none_' id]);
        else
            word = {'agb_least', 'agb_most'};
            u = [' ' unit];
            if strcmp(unit, '–')
                u = '';
            end
            text = gbd.calc.shared.say(word{1 + most}, beside(value, limit), u, beside(limit, value), u);
            if strcmp(unit, '%')
                text = gbd.calc.shared.say('agb_most_pct', beside(value, limit), beside(limit, value));
            end
        end
        c(end + 1) = struct('id', id, 'name_tr', name{1}, 'name_en', name{2}, 'value', value, 'limit', limit, ...
            'unit', unit, 'state', state, 'text_tr', text{1}, 'text_en', text{2});
    end
end

function t = beside(x, other)
% The number x in both languages, with as many digits as tell it from the other one.
digits = 3;
text = @(y) gbd.ui.fmt(y, 'en', 'Significant', digits);
while digits < 6 && x ~= other && strcmp(text(x), text(other))
    digits = digits + 1;
    text = @(y) gbd.ui.fmt(y, 'en', 'Significant', digits);
end
t = {gbd.ui.fmt(x, 'tr', 'Significant', digits), text(x)};
end
