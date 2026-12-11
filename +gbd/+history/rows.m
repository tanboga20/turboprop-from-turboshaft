function t = rows(H, lang)
%ROWS The table of a run history in the format of a language.
%   t = gbd.history.rows(H, lang) is one row per entry of the history H (in its order,
%   newest first), as text in the format of lang ('tr' or 'en'): the columns no, time,
%   inputs (power, speeds and ratio), arch (with its mode), teeth, N, mass and state
%   (the summary's word, or the first line of the message of a run without a design);
%   '—' for what the run did not give.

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
        inputs = sprintf('%s kW · %s → %s rpm · i = %s', gbd.ui.fmt(v.P_TO_kW, lang), ...
            gbd.ui.fmt(v.n_out_rpm, lang), gbd.ui.fmt(v.n_prop_rpm, lang), ...
            gbd.ui.fmt(v.n_out_rpm / v.n_prop_rpm, lang, 'Decimals', 3));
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
    t(end + 1, :) = cellfun(@string, {sprintf('%d', e.no), time, inputs, arch, teeth, N, mass, state}, ...
        'UniformOutput', false); %#ok<AGROW>
end
end
