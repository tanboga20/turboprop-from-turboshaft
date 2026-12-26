function out = compute(in)
%COMPUTE The stand-in calculator: torsion of a solid shaft under a load spectrum.
%   out = stubcalc.compute(in) follows the calculator contract (gbd.calc.validateOut):
%     T = 9549.297 P/n                    torque [N·m] from the power [kW] and speed [rpm]
%     tau = 16 T 10^3 / (pi d^3)          torsional stress [MPa] of the solid shaft
%     tau_eq = tau (sum t_i (p_i/100)^3 / sum t_i)^(1/3)
%                                         the cubic mean over the spectrum (time shares
%                                         t_i, power shares p_i in %)
%   Checks: tau, tau_eq at most the permissible stress of the steel (300 MPa for
%   carb_1500, 250 MPa for carb_1300: constants of this stand-in); spectrum_sum, the
%   time shares adding up to 100 %. The headline is tau_eq with the state of the checks
%   (a finding first, then not evaluated). Every missing or out-of-range input gives a
%   warning on its field with the direction and the range (a speed of zero or less an
%   error), and while one input is invalid no check is evaluated: each says why. The
%   first warning, always there, is a note without a field. One drawing: tau against d.
%
%   Shared helper of the tests (not a test itself).

S = stubcalc.spec();
warnings = gbd.calc.warn('stub', '', 'info', ...
    {'Taslak araç: sonuçları yalnız denemeler içindir.', 'A stand-in tool: its results are for trials only.'}, ...
    {'Gerçek bir mil hesabı için Mil aracını kullanın.', 'Use the Shaft tool for a real shaft calculation.'});
ok = struct();
for d = S.inputs(strcmp({S.inputs.type}, 'number'))
    [ok.(d.id), w] = numberWarning(d, in.(d.id));
    warnings = [warnings, w]; %#ok<AGROW>
end
allowed = struct('carb_1500', 300, 'carb_1300', 250);
steel = in.gear_steel;
ok.gear_steel = (ischar(steel) || isstring(steel)) && isfield(allowed, char(steel));
if ~ok.gear_steel
    warnings(end + 1) = gbd.calc.warn('steel', 'gear_steel', 'warning', ...
        {'Çelik seçilmemiş.', 'No steel is chosen.'}, ...
        {'Listeden bir çelik seçin.', 'Choose a steel from the list.'});
end
t = in.spectrum;
ok.spectrum = istable(t) && height(t) > 0 && all(ismember({'share_pct', 'power_pct'}, ...
    t.Properties.VariableNames)) && all(isfinite([t.share_pct; t.power_pct])) ...
    && all([t.share_pct; t.power_pct] >= 0) && sum(t.share_pct) > 0;
if ~ok.spectrum
    warnings(end + 1) = gbd.calc.warn('spectrum', 'spectrum', 'warning', ...
        {'Yük spektrumunda eksik ya da negatif bir değer var.', 'The load spectrum holds a missing or negative value.'}, ...
        {'Her hücreye sıfır ya da daha büyük bir pay yazın: izinli aralık 0 – 100 %.', ...
        'Write a share of zero or more in every cell: allowed range 0 – 100 %.'});
end

rows = gbd.calc.row();
checks = gbd.calc.check();
figures = {};
loads = ok.P_kW && ok.n_rpm;
if loads
    T = 9549.297 * in.P_kW / in.n_rpm;
    rows(end + 1) = gbd.calc.row('T', {'Tork', 'Torque'}, 'T', T, 'N·m', ...
        {'T = 9549,297 P/n', 'T = 9549.297 P/n'}, 'Shigley');
end
if loads && ok.d_mm
    tau = 16 * T * 1e3 / (pi * in.d_mm^3);
    rows(end + 1) = gbd.calc.row('tau', {'Burulma gerilmesi', 'Torsional stress'}, '\tau', tau, 'MPa', ...
        {'τ = 16 T/(π d³)', 'τ = 16 T/(π d³)'}, 'Shigley');
    figures = {@(ax, lang) drawStress(ax, lang, T, in.d_mm)};
end
if loads && ok.d_mm && ok.spectrum
    share = t.share_pct;
    tauEq = tau * (sum(share .* (t.power_pct / 100).^3) / sum(share))^(1 / 3);
    rows(end + 1) = gbd.calc.row('tau_eq', {'Eşdeğer burulma gerilmesi', 'Equivalent torsional stress'}, ...
        '\tau_{eq}', tauEq, 'MPa', {'küp ortalama', 'cubic mean'}, 'Shigley');
end
evaluated = all(cell2mat(struct2cell(ok)));
if evaluated
    limit = allowed.(char(steel));
    if tauEq <= limit
        checks(end + 1) = gbd.calc.check('tau', {'Burulma gerilmesi', 'Torsional stress'}, 'pass', ...
            tauEq, limit, 'MPa', {'', ''});
    else
        checks(end + 1) = gbd.calc.check('tau', {'Burulma gerilmesi', 'Torsional stress'}, 'finding', ...
            tauEq, limit, 'MPa', {'Gerilme izinli değerin üstünde: çapı artırın.', ...
            'The stress is above the permissible value: increase the diameter.'});
    end
else
    checks(end + 1) = gbd.calc.check('tau', {'Burulma gerilmesi', 'Torsional stress'}, 'not_evaluated', ...
        NaN, NaN, 'MPa', {'Güç, devir, çap, çelik ve spektrum geçerli olmadan gerilme hesaplanamaz.', ...
        'The stress needs a valid power, speed, diameter, steel and spectrum.'});
end
if evaluated
    total = sum(t.share_pct);
    state = 'pass';
    reason = {'', ''};
    if abs(total - 100) > 1e-6
        state = 'finding';
        reason = {'Süre payları toplamı 100 % olmalı.', 'The time shares must add up to 100 %.'};
    end
    checks(end + 1) = gbd.calc.check('spectrum_sum', {'Süre payları toplamı', 'Sum of the time shares'}, ...
        state, total, 100, '%', reason);
else
    checks(end + 1) = gbd.calc.check('spectrum_sum', {'Süre payları toplamı', 'Sum of the time shares'}, ...
        'not_evaluated', NaN, 100, '%', {'Geçersiz bir girdi var: önce uyarıları giderin.', ...
        'An input is invalid: clear the warnings first.'});
end

states = {checks.state};
if any(strcmp(states, 'finding'))
    state = 'finding';
elseif any(strcmp(states, 'not_evaluated'))
    state = 'not_evaluated';
else
    state = 'pass';
end
value = NaN;
if evaluated
    value = tauEq;
end
out.headline = struct('label_tr', 'Eşdeğer burulma gerilmesi', 'label_en', 'Equivalent torsional stress', ...
    'value', value, 'unit', 'MPa', 'state', state);
if evaluated
    out.summary_tr = sprintf('Tork %s N·m, eşdeğer burulma gerilmesi %s MPa.', ...
        gbd.ui.fmt(T, 'tr'), gbd.ui.fmt(tauEq, 'tr'));
    out.summary_en = sprintf('Torque %s N·m, equivalent torsional stress %s MPa.', ...
        gbd.ui.fmt(T, 'en'), gbd.ui.fmt(tauEq, 'en'));
else
    out.summary_tr = 'Eksik ya da geçersiz bir girdi var: uyarılara bakın.';
    out.summary_en = 'An input is missing or invalid: see the warnings.';
end
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = figures;
out.zero_load = false;
end

function [ok, w] = numberWarning(d, x)
% Whether number input d holds a usable value x, and the warning on its field if not:
% missing, out of its range (with the direction), a speed of zero or less an error.
range = {sprintf('%s – %s %s', gbd.ui.fmt(d.lo, 'tr'), gbd.ui.fmt(d.hi, 'tr'), d.unit), ...
    sprintf('%s – %s %s', gbd.ui.fmt(d.lo, 'en'), gbd.ui.fmt(d.hi, 'en'), d.unit)};
w = gbd.calc.warn();
ok = isnumeric(x) && isscalar(x) && isfinite(x) && x >= d.lo && x <= d.hi;
if ok
    return
end
severity = 'warning';
if ~(isnumeric(x) && isscalar(x) && ~isnan(x))
    msg = {sprintf('%s girilmemiş.', d.label_tr), sprintf('%s is not given.', d.label_en)};
    action = {['Bir değer girin: izinli aralık ' range{1} '.'], ['Enter a value: allowed range ' range{2} '.']};
elseif x < d.lo
    msg = {sprintf('%s izinli aralığın altında.', d.label_tr), sprintf('%s is below its allowed range.', d.label_en)};
    action = {['Artırın: izinli aralık ' range{1} '.'], ['Increase it: allowed range ' range{2} '.']};
    if strcmp(d.id, 'n_rpm') && x <= 0
        severity = 'error';
    end
else
    msg = {sprintf('%s izinli aralığın üstünde.', d.label_tr), sprintf('%s is above its allowed range.', d.label_en)};
    action = {['Azaltın: izinli aralık ' range{1} '.'], ['Decrease it: allowed range ' range{2} '.']};
end
w = gbd.calc.warn(d.id, d.id, severity, msg, action);
end

function title = drawStress(ax, lang, T, d)
% The drawing: tau against the diameter around d, the diameter of the inputs marked.
dd = linspace(0.5 * d, 2 * d, 60);
plot(ax, dd, 16 * T * 1e3 ./ (pi * dd.^3), 'LineWidth', 1.5);
hold(ax, 'on');
plot(ax, d, 16 * T * 1e3 / (pi * d^3), 'o', 'MarkerSize', 7);
hold(ax, 'off');
xlabel(ax, 'd [mm]');
ylabel(ax, 'τ [MPa]');
if strcmp(lang, 'tr')
    title = 'Gerilme ve çap';
else
    title = 'Stress and diameter';
end
end
