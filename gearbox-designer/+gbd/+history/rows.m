function t = rows(H, lang)
%ROWS The table of a run history in the format of a language.
%   t = gbd.history.rows(H, lang) is one row per entry of the history H (in its order,
%   newest first), as text in the format of lang ('tr' or 'en'): the columns no, time,
%   inputs (power, speeds and ratio), arch (with its mode), teeth, N, mass and state
%   (the summary's word, or the first line of the message of a run without a design);
%   '—' for what the run did not give. With a flat rating (flat_pct given, 0 to below
%   100) the power is the flat-rated one, P_TO_kW (1 − flat_pct/100), with the rating
%   (ui_hist_flat), as it sized the gearbox. A goal other than the lightest design is named. Every cell is plain text, its symbols in the
%   plain form (gbd.ui.prose: zs, mn).

names = {'no', 'time', 'inputs', 'arch', 'teeth', 'N', 'mass', 'state'};
t = table('Size', [0 numel(names)], 'VariableTypes', repmat({'string'}, 1, numel(names)), ...
    'VariableNames', names);
T = gbd.ui.str(lang);
formats = struct('tr', 'dd.MM.yyyy HH:mm:ss', 'en', 'yyyy-MM-dd HH:mm:ss');
for e = H
    s = gbd.history.summaryWith(e.summary);
    v = e.inputs.values;
    inputs = '—';
    if all(isfield(v, {'P_TO_kW', 'n_out_rpm', 'n_prop_rpm'})) ...
            && all(cellfun(@(x) isnumeric(x) && isscalar(x) && isreal(x), ...
            {v.P_TO_kW, v.n_out_rpm, v.n_prop_rpm}))
        power = sprintf('%s kW', gbd.ui.fmt(v.P_TO_kW, lang));
        if isfield(v, 'flat_pct') && isnumeric(v.flat_pct) && isscalar(v.flat_pct) ...
                && v.flat_pct >= 0 && v.flat_pct < 100
            power = sprintf(T.ui_hist_flat, gbd.ui.fmt(v.P_TO_kW * (1 - v.flat_pct / 100), lang), ...
                gbd.ui.fmt(v.flat_pct, lang, 'Significant', 3));
        end
        inputs = sprintf('%s · %s → %s rpm · i = %s', power, ...
            gbd.ui.fmt(v.n_out_rpm, lang), gbd.ui.fmt(v.n_prop_rpm, lang), ...
            gbd.ui.fmt(v.n_out_rpm / v.n_prop_rpm, lang, 'Decimals', 3));
    end
    if isfield(v, 'objective') && ~isempty(v.objective) && ~strcmp(v.objective, 'min_mass')
        inputs = sprintf('%s · %s', inputs, sprintf(T.goalpage_slot, gbd.ui.choiceName('objective', char(v.objective), lang)));
    end
    arch = '—';
    if ~isempty(s.arch)
        arch = s.arch;
        if any(strcmp(s.mode, {'forced', 'auto'}))
            arch = sprintf('%s (%s)', arch, T.(['ui_hist_' s.mode]));
        end
    end
    [teeth, N, mass] = deal('—');
    if ~isempty(s.teeth)
        teeth = s.teeth;
    end
    if ischar(s.N) || isstring(s.N)              % the counts of several stages: '3 + 5'
        N = char(s.N);
    elseif isfinite(s.N)
        N = sprintf('%d', s.N);
    end
    if isfinite(s.mass)
        mass = gbd.ui.fmt(s.mass, lang, 'Decimals', 2);
    end
    if s.ok
        state = T.ui_hist_ok;
    else
        state = strtrim(extractBefore([char(s.(['message_' lang])) newline], newline));
        if isempty(state)
            state = T.ui_hist_failed;
        end
    end
    time = char(datetime(e.time, 'ConvertFrom', 'datenum', 'Format', formats.(lang)));
    t(end + 1, :) = cellfun(@(x) string(gbd.ui.prose(x, 'plain')), ...
        {sprintf('%d', e.no), time, inputs, arch, teeth, N, mass, state}, ...
        'UniformOutput', false); %#ok<AGROW>
end
end
