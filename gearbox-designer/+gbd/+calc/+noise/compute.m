function out = compute(in)
%COMPUTE The noise calculator: an index to compare designs and a range in decibel.
%   out = gbd.calc.noise.compute(in) follows the calculator contract (gbd.calc.validateOut) for the
%   inputs in of gbd.calc.noise.spec. The headline is the index of the gearbox in cruise
%   (gbd.calc.noise.index): the lower, the quieter. Beside it stand the index at the maximum
%   continuous torque, the range of the sound power from the published ways
%   (gbd.calc.noise.published, soundRange), for a planetary gearbox the level of units of industry
%   to compare with (gbd.calc.noise.industrial), the frequencies, the transmission error and the force
%   of each mesh, and what would change the index: no tip relief, a relief for the cruise, helical
%   teeth, a slower engine.
%
%   Checks: eps (every transverse contact ratio at least 1), contact (in cruise the tooth force
%   swings by less than its mean, so the teeth stay together) and, with an own limit, level
%   (the upper end of the range at most that limit). Warnings: a row of the table that describes
%   no mesh, the finding of each check, no load, and notes on a mesh outside the range of the
%   helicopter formula and on the difference to the other design.
%   Every text comes from data/strings/noise.csv.

S = gbd.calc.noise.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, usedInputs(in, S));

% ---------------------------------------------------------------- the meshes
if ~any(strcmp(bad, 'nz_mesh'))
    names = S.inputs(strcmp({S.inputs.id}, 'nz_mesh')).default.Properties.VariableNames;
    k = 1;
    if all(ismember(names, in.nz_mesh.Properties.VariableNames))
        k = find(~all(isfinite(in.nz_mesh{:, :}), 2) | ~meshOk(in.nz_mesh), 1);
    end
    if ~isempty(k)
        warnings(end + 1) = gbd.calc.warn('noise_row', 'nz_mesh', 'warning', ...
            say('noise_row_msg', label.nz_mesh, k), say('noise_row_action', k));
        bad{end + 1} = 'nz_mesh';
    elseif ~any(in.nz_mesh.count > 0)
        warnings(end + 1) = gbd.calc.warn('noise_row', 'nz_mesh', 'warning', ...
            say('noise_empty_msg', label.nz_mesh), say('noise_empty_action'));
        bad{end + 1} = 'nz_mesh';
    end
end
M = [];
eps_min = NaN;
if ~any(strcmp(bad, 'nz_mesh'))
    M = meshesOf(in.nz_mesh);
    eps_min = min(arrayfun(@(m) real(m.g.eps_alpha), M));
end

% ---------------------------------------------------------------- the noise
ALL = {S.inputs.id};
why = inputReason(bad, ALL, label);
[index, atMax, swing] = deal(NaN);
range = [NaN NaN];
zeroLoad = false;
ways = [];
D = [];
if isempty(bad)
    share = in.nz_share / 100;
    fit = 1;
    switch char(in.nz_relief)
        case 'cruise'
            fit = share;
        case 'none'
            [M.C_a] = deal(0);
        case 'own'
            [M.C_a] = deal(in.nz_Ca_um);
    end
    zeroLoad = share == 0 || all([M.T1] == 0);
    ways = gbd.calc.noise.published(M, 1000 * in.nz_P_kW, in.nz_n_rpm);
    range = gbd.calc.noise.soundRange(ways);
    if eps_min >= 1 && ~zeroLoad && all(arrayfun(@(m) m.g.z1 * m.n1 / 60, M) > 20000)
        why = say('noise_reason_unheard');
    elseif eps_min >= 1 && ~zeroLoad
        [index, D] = gbd.calc.noise.index(M, share, fit);
        atMax = gbd.calc.noise.index(M, 1, fit);
        g = [M.g];
        swing = max(cellfun(@sum, {D.F}) ./ max([D.w] .* [g.b], realmin));
    elseif zeroLoad
        swing = Inf;
        why = say('noise_reason_load');
    else
        why = say('noise_reason_eps');
    end
end
known = isfinite(index);

% ---------------------------------------------------------------- checks
checks = gbd.calc.check();
checks(end + 1) = gbd.calc.shared.limitCheck('eps', say('noise_check_eps'), eps_min, 1, '–', 'min', ...
    inputReason(bad, {'nz_mesh'}, label));
checks(end + 1) = gbd.calc.shared.limitCheck('contact', say('noise_check_contact'), swing, 1, '–', 'max', why, zeroLoad);
if isfield(in, 'nz_limit_dB') && ~isempty(in.nz_limit_dB) && ~any(strcmp(bad, 'nz_limit_dB'))
    checks(end + 1) = gbd.calc.shared.limitCheck('level', say('noise_check_level'), range(2), in.nz_limit_dB, 'dB', ...
        'max', inputReason(bad, {'nz_P_kW', 'nz_n_rpm', 'nz_mesh'}, label));
end

% ---------------------------------------------------------------- warnings on the result
states = {checks.state};
if strcmp(states{1}, 'finding')
    warnings(end + 1) = gbd.calc.warn('noise_eps_low', 'nz_mesh', 'warning', ...
        say('noise_eps_low_msg', gbd.calc.shared.short(eps_min, 1)), say('noise_eps_low_action'));
end
if strcmp(states{2}, 'finding')
    field = 'nz_share';
    if strcmp(in.nz_relief, 'own')
        field = 'nz_Ca_um';
    end
    warnings(end + 1) = gbd.calc.warn('noise_contact', field, 'warning', ...
        say('noise_contact_msg', gbd.calc.shared.short(swing, 1)), ...
        say(['noise_contact_action_' field], label.(field)));
end
if numel(states) > 2 && strcmp(states{3}, 'finding')
    warnings(end + 1) = gbd.calc.warn('noise_level', 'nz_limit_dB', 'warning', ...
        say('noise_level_msg', range(2), in.nz_limit_dB), say('noise_level_action'));
end
if zeroLoad
    field = 'nz_mesh';
    if in.nz_share == 0
        field = 'nz_share';
    end
    warnings(end + 1) = gbd.calc.warn('noise_no_load', field, 'info', ...
        say('noise_no_load_msg'), say('noise_no_load_action', label.(field)));
end
if ~isempty(ways) && ways(1).valid
    d = ways(1).detail;
    out_ = find(~[d.valid] & ~isnan([d.L]));
    for k = out_
        warnings(end + 1) = gbd.calc.warn('noise_range', 'nz_mesh', 'info', say('noise_range_msg', nameOf(M(k)), ...
            gbd.calc.shared.short(d(k).f), gbd.calc.shared.short(d(k).T)), say('noise_range_action')); %#ok<AGROW>
    end
end

% ---------------------------------------------------------------- result rows
rows = gbd.calc.row();
difference = NaN;
if known
    INDEX = 'NASA TM-106647, CP-2052';
    addRow('I_c', {}, 'I_{c}', index, 'dB', say('noise_m_index'), INDEX);
    addRow('I_mc', {}, 'I_{mc}', atMax, 'dB', say('noise_m_index_mc'), INDEX);
    if isfield(in, 'nz_ref_dB') && ~isempty(in.nz_ref_dB)
        difference = index - in.nz_ref_dB;
        addRow('dI_ref', {}, '\Delta I_{ref}', difference, 'dB', say('noise_m_ref'), INDEX);
    end
end
if ~isempty(ways)
    addRow('L_lo', {}, 'L_{W,1}', range(1), 'dB', say('noise_m_range'), 'NASA CP-2052, CR-191057, TM-105331, UFC 3-450-01');
    addRow('L_hi', {}, 'L_{W,2}', range(2), 'dB', say('noise_m_range'), 'NASA CP-2052, CR-191057, TM-105331, UFC 3-450-01');
    from = struct('heli', 'NASA CP-2052, p. 668', 'trend', 'NASA CR-191057, Fig. 47', 'ratio', 'NASA TM-105331, p. 2', ...
        'general', 'UFC 3-450-01, (B-17)');
    for w = ways
        word = 'in';
        if ~w.valid
            word = 'out';
        end
        method = say(['noise_m_' w.id '_' word]);
        if strcmp(w.id, 'ratio')
            addRow('L_ratio_lo', {}, 'L_{W,q1}', w.low, 'dB', method, from.ratio);
            addRow('L_ratio_hi', {}, 'L_{W,q2}', w.high, 'dB', method, from.ratio);
        else
            symbols = struct('heli', 'L_{W,h}', 'trend', 'L_{W,t}', 'general', 'L_{W,g}');
            addRow(['L_' w.id], {}, symbols.(w.id), w.low, 'dB', method, from.(w.id));
        end
    end
    if any([M.z_c] > 0)                    % a planetary stage: beside it those of industry
        addRow('L_industrial', {}, 'L_{WA}', gbd.calc.noise.industrial(in.nz_P_kW), 'dB(A)', ...
            say('noise_m_industrial'), 'ISO 8579-1:2002, Fig. B.11');
    end
end
if known
    % what would change the index
    what = @(X, s, f) gbd.calc.noise.index(X, s, f) - index;
    if ~strcmp(in.nz_relief, 'none')
        addRow('dI_none', {}, '\Delta I_{0}', what(with(M, 'C_a', 0), share, fit), 'dB', say('noise_m_what'), INDEX);
    end
    if any(strcmp(in.nz_relief, {'max', 'none'})) && share ~= 1
        addRow('dI_fit', {}, '\Delta I_{c}', what(with(M, 'C_a', NaN), share, share), 'dB', say('noise_m_what'), INDEX);
    end
    addRow('dI_slow', {}, '\Delta I_{n}', what(slower(M), share, fit), 'dB', say('noise_m_what'), INDEX);
    if any(arrayfun(@(m) m.g.eps_beta < 1, M))
        addRow('dI_helix', {}, '\Delta I_{\beta}', what(helical(M), share, fit), 'dB', say('noise_m_what'), INDEX);
    end
    for k = 1:numel(M)
        n = sprintf('%d', k);
        m = M(k);
        d = D(k);
        part = @(key) say(['noise_row_' key], nameOf(m));
        addRow(['f_' n], part('f'), ['f_{' n '}'], d.f, 'Hz', say('noise_m_f'), 'NASA CP-2052');
        addRow(['eps_' n], part('eps'), ['\epsilon_{\gamma,' n '}'], m.g.eps_alpha + m.g.eps_beta, '–', say('noise_m_eps'), ...
            'ISO 21771');
        addRow(['Ca_' n], part('Ca'), ['C_{a,' n '}'], d.C_a, 'µm', say(['noise_m_Ca_' char(in.nz_relief)]), ...
            'Pedrero et al. 2019, (11)');
        addRow(['e_' n], part('e'), ['e_{' n '}'], d.H(1), 'µm', say('noise_m_e'), 'Pedrero et al. 2019, (12), (13)');
        addRow(['F_' n], part('F'), ['F_{' n '}'], d.F(1), 'N', say('noise_m_F'), 'ISO 6336-1:2019');
        addRow(['R_' n], part('R'), ['R_{' n '}'], d.R(1), 'dB', say('noise_m_R'), 'NASA/CR-2001-210939, p. 91');
        addRow(['q_' n], part('q'), ['q_{' n '}'], 100 * sum(10.^(d.level / 10)) / sum(10.^([D.level] / 10)), '%', ...
            say('noise_m_q'), INDEX);
    end
end

% ---------------------------------------------------------------- headline, summary, drawings
out.headline = gbd.calc.shared.headline(say('noise_headline'), index, 'dB', checks);
if known
    t = say('noise_summary', gbd.calc.shared.short(index), range(1), range(2));
    if ~isnan(difference)
        word = 'same';
        if difference < -gbd.calc.noise.resolution()
            word = 'quiet';
        elseif difference > gbd.calc.noise.resolution()
            word = 'loud';
        end
        t = strcat(t, {' '}, say(['noise_summary_' word], gbd.calc.shared.short(abs(difference))));
    end
else
    t = say('noise_summary_none', why);
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = zeroLoad;
if known
    [~, k] = max(arrayfun(@(d) sum(10.^(d.level / 10)), D));
    out.figures = {@(ax, lang) drawWays(ax, lang, ways, range), ...
        @(ax, lang) drawError(ax, lang, M(k), D(k), nameOf(M(k)), share), ...
        @(ax, lang) drawTorque(ax, lang, M, share, fit), ...
        @(ax, lang) drawNasa(ax, lang)};
end

    function addRow(id, text, symbol, x, unit, method, source)
        % A result row, kept only when its value is a number.
        if ~(isscalar(x) && isfinite(x))
            return
        end
        if isempty(text)
            text = say(['noise_row_' id]);
        end
        rows(end + 1) = gbd.calc.row(id, text, symbol, x, unit, method, source);
    end
end

function ids = usedInputs(in, S)
% The inputs this calculation reads: the amount of the relief only when it is entered.
ids = {S.inputs.id};
if ~(isfield(in, 'nz_relief') && isequal(char(string(in.nz_relief)), 'own'))
    ids = setdiff(ids, {'nz_Ca_um'}, 'stable');
end
end

function M = meshesOf(t)
% The meshes of the table, those of count 0 left out, in the form of gbd.calc.noise.meshes.
M = struct('g', {}, 'T1', {}, 'n1', {}, 'count', {}, 'z_c', {}, 'C_a', {}, 'L', {});
for k = reshape(find(t.count > 0), 1, [])
    g = gear_geometry(t.z1(k), t.z2(k), t.mn_mm(k), t.beta_deg(k), t.b_mm(k), t.ring(k) == 1, 20);
    M(end + 1) = struct('g', g, 'T1', t.T1_Nm(k), 'n1', t.n1_rpm(k), 'count', t.count(k), 'z_c', t.z_c(k), ...
        'C_a', NaN, 'L', NaN); %#ok<AGROW>
end
end

function ok = meshOk(t)
% The rows that describe a mesh: whole tooth counts, the ring the larger gear by more than the
% planet takes, sizes and speed above zero, the middle gear one of the two gears or none.
whole = @(x) x == round(x);
ok = whole(t.z1) & whole(t.z2) & whole(t.count) & t.z1 >= 5 & t.z2 >= t.z1 & t.mn_mm > 0 & t.b_mm > 0 ...
    & t.beta_deg <= 45 & t.n1_rpm > 0 & (t.ring == 0 | (t.ring == 1 & t.z2 > t.z1)) ...
    & (t.z_c == 0 | t.z_c == t.z1 | t.z_c == t.z2);
end

function M = with(M, field, value)
[M.(field)] = deal(value);
end

function M = slower(M)
for k = 1:numel(M)
    M(k).n1 = 0.9 * M(k).n1;
end
end

function M = helical(M)
% The same meshes with an overlap ratio of 1 at least: teeth so oblique that the next one starts
% at one side of the width when the last one starts at the other.
for k = 1:numel(M)
    M(k).g.eps_beta = max(1, M(k).g.eps_beta);
end
end

function n = nameOf(m)
% A mesh in words, with its tooth counts.
kind = 'pair';
if m.z_c > 0
    kind = 'sun';
    if m.g.internal
        kind = 'ring';
    end
end
n = say(['noise_mesh_' kind], sprintf('%d/%d', m.g.z1, m.g.z2));
end

function why = inputReason(bad, ids, label)
% The reason {tr, en} of a check that needs the inputs ids, naming those at fault; {} when none is.
hit = ids(ismember(ids, bad));
why = {};
if isempty(hit)
    return
end
tr = strjoin(cellfun(@(id) label.(id){1}, hit, 'UniformOutput', false), ', ');
en = strjoin(cellfun(@(id) label.(id){2}, hit, 'UniformOutput', false), ', ');
why = say('noise_reason_inputs', {tr, en});
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
