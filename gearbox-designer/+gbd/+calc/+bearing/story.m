function Y = story(in, out)
%STORY What the rolling bearing calculation does, step by step, for its report.
%   Y = gbd.calc.bearing.story(in, out) for the inputs in and their result out
%   (gbd.calc.bearing.compute), with the fields of gbd.calc.tell. The equivalent load is
%   shown for the row of the load table that tires the bearing most. The load ratings and
%   the mean diameter of a bearing taken from the catalogue are read back from the rows
%   they enter. The texts: data/strings/storybearing.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id)) && all(isfinite(out.rows(strcmp(ids, id)).value));
value = @(id) out.rows(strcmp(ids, id)).value;
label = @(key) say(key);
check = strcmp(char(in.brg_mode), 'check');
ball = ~strcmp(char(in.brg_type), 'cyl_roller');
[p, root] = deal('3', '(1/3)');
if ~ball
    [p, root] = deal('(10/3)', '(3/10)');
end
n = str2double(p(p == '3'));                         % the exponent as a number
if ~ball
    n = 10 / 3;
end
s = gbd.calc.step();

if has('P_eq')
    % ---- the load
    t = in.load_spectrum;
    P = arrayfun(@(k) value(sprintf('P_%d', k)), 1:height(t)).';
    [~, k] = max(t.share_pct .* P.^n);
    X = value('X');
    Yf = value('Y');
    name = [label('X'); label('Y'); label('Fr'); label('Fa')];
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text', k), '«X» «F_r» + «Y» «F_a»', sprintf('P_%d', k), none, ...
        'Values', [{'X', X(min(k, end)), '–'; 'Y', Yf(min(k, end)), '–'; 'F_r', t.Fr_N(k), 'N'; 'F_a', t.Fa_N(k), 'N'}, name]);
    if height(t) == 1
        s(end + 1) = gbd.calc.step(none, say('1_one'));
    elseif height(t) <= 3
        terms = arrayfun(@(j) sprintf('«t_%d» «P_{%d}»^%s', j, j, p), 1:height(t), 'UniformOutput', false);
        V = arrayfun(@(j) [{sprintf('t_%d', j), t.share_pct(j) / 100, '–'}, say('t', j)], 1:height(t), 'UniformOutput', false);
        s(end + 1) = gbd.calc.step(none, say('1_sum'), ['(' strjoin(terms, ' + ') ')^' root], 'P_eq', none, ...
            'Values', vertcat(V{:}));
    else
        s(end + 1) = gbd.calc.step(none, say('1_many', gbd.calc.shared.short(value('P_eq'))));
    end
end

if has('L10') && has('nu1')
    % ---- the basic life
    C = [{'C', value('P_eq') * value('L10')^(1 / n), 'N'}, label('C')];
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text'), ['(«C»/«P_{eq}»)^' p], 'L10', none, 'Values', C);
    s(end + 1) = gbd.calc.step(none, say('2_hours'), '10^6 «L_{10}»/(60 «n»)', 'L10h');

    % ---- the oil film
    Dpw = (4500 / (value('nu1') * sqrt(in.n_rpm)))^2;
    tpl = '4500/sqrt(«n» «D_{pw}»)';
    if in.n_rpm < 1000
        Dpw = (45000 * in.n_rpm^-0.83 / value('nu1'))^2;
        tpl = '45000/(«n»^0.83 sqrt(«D_{pw}»))';
    end
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text'), tpl, 'nu1', none, 'Values', ...
        [{'D_{pw}', Dpw, 'mm'}, label('Dpw')]);
    s(end + 1) = gbd.calc.step(none, say('3_kappa'), '«\nu»/«\nu_1»', 'kappa');
    if has('Lnm_h')
        s(end + 1) = gbd.calc.step(say('4_title'), say('4_text'));
        tpl = '«a_1» «a_{ISO}» «L_{10h}»';
        if any(strcmp(ids, 'a_S'))
            s(end + 1) = gbd.calc.step(none, say('4_steel'));
            tpl = '«a_1» «L_{10h}» max(«a_{ISO}», «a_S» min(«a_{ISO}», 1))';
        end
        if isscalar(value('aISO'))
            s(end + 1) = gbd.calc.step(none, none, tpl, 'Lnm_h');
        else
            s(end + 1) = gbd.calc.step(none, say('4_many', gbd.calc.shared.short(value('Lnm_h'))));
        end
    end
end
if has('P0') && (in.Fr0_N > 0 || in.Fa0_N > 0)
    % ---- the static load
    F = gbd.calc.bearing.factors();
    f = F.types(F.types.type == string(in.brg_type), :);
    s(end + 1) = gbd.calc.step(say('5_title'), say('5_text'), ...
        'max(«X_0» «F_{r0}» + «Y_0» «F_{a0}», «F_{r0}»)', 'P0', none, 'Values', ...
        [{'X_0', f.X0, '–'}, label('X0'); {'Y_0', f.Y0, '–'}, label('Y0')]);
    if has('s0')
        s(end + 1) = gbd.calc.step(none, say('5_safety'), '«C_0»/«P_0»', 's0', none, 'Values', ...
            [{'C_0', value('s0') * value('P0'), 'N'}, label('C0')]);
    end
end
if has('DN')
    s(end + 1) = gbd.calc.step(say('6_title'), say('6_text'), '«d» «n» «k_{os}»', 'DN');
end
if has('C_req')
    tpl = '(60 «n» «L_{10,req}»/10^6)';
    if any(strcmp(ids, 'a_S'))
        tpl = '(60 «n» «L_{10,req}»/(10^6 «a_S»))';
    end
    s(end + 1) = gbd.calc.step(say('7_title'), say('7_text'), ['«P_{eq}» ' tpl '^' root], 'C_req');
    s(end + 1) = gbd.calc.step(none, say('7_static'), '«s_{0,min}» «P_0»', 'C0_req');
end
if ~check
    s(end + 1) = gbd.calc.step(say('8_title'), say('8_text'));
end

unused = {'Dmax_mm', 'Bmax_mm'};
if ~check
    unused = {'C_N', 'C0_N', 'Cu_N', 'D_mm', 'nlim_rpm', 'f0'};
elseif ~strcmp(char(in.brg_type), 'deep_groove')
    unused{end + 1} = 'f0';
end
if ~isempty(in.nuop_cSt)
    unused = [unused, {'nu40_cSt', 'nu100_cSt', 'Top_C'}];
end
Y = gbd.calc.tell('storybearing', leadOf(in, out, check), s, {'life', 'life'; 'static', 'static'; 'speed', 'speed'
    'DN', 'DN'; 'axial', 'axial'; 'candidates', 'candidates'; 'tilt', 'tilt'}, unused);
end

function t = leadOf(in, out, check)
% Whether the bearing lasts, or which one of the catalogue is chosen.
state = @(id) char([out.checks(strcmp({out.checks.id}, id)).state]);
h = out.headline;
if ~check
    pick = out.pick;
    if strcmp(state('candidates'), 'finding')
        t = say('lead_nofit');
        return
    elseif ~any(strcmp(pick.result, {'standard', 'order', 'ask'})) || ~isfinite(h.value)
        t = say('lead_open');
        return
    end
    key = 'select';
    if ~strcmp(pick.result, 'standard')
        key = pick.result;
        if strcmp(key, 'order') && ~pick.sure
            key = 'confirm';
        end
    end
    t = say(['lead_' key], pick.designation, gbd.calc.shared.short(h.value, in.L10req_h), in.L10req_h);
elseif ~isfinite(h.value)
    t = say('lead_open');
    return
else
    word = {'lead_short', 'lead_long'};
    t = say(word{1 + strcmp(state('life'), 'pass')}, gbd.calc.shared.short(h.value, in.L10req_h), in.L10req_h);
end
others = {'static', 'speed', 'DN', 'axial'};
for k = 1:numel(others)
    if strcmp(state(others{k}), 'finding')
        t = strcat(t, {' '}, say(['lead_' others{k}]));
        return
    end
end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storybearing_' key], varargin{:});
end
