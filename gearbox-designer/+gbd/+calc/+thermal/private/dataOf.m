function D = dataOf(M, A)
%DATAOF The numbers of the temperature page for Excel and CSV.
%   D = dataOf(M, A) is a list of gbd.report.dataset: every temperature with its range at every
%   operating point, the clearances and fits, the temperatures of the cold start and the parts
%   of the section drawing, whose filled shapes the export cannot read.

pair = @(c) cellfun(@(tr, en) {tr, en}, c(:, 1), c(:, 2), 'UniformOutput', false);
head = @(key, varargin) gbd.calc.shared.say(['thermal_data_' key], varargin{:});
say = @(key, varargin) gbd.calc.shared.say(key, varargin{:});

T = table((1:numel(M.N.id)).', pair(M.label));
L = {head('row'), head('place')};
U = {'#', '–'};
for s = A.steady
    T = [T, array2table([s.mid, s.lo, s.hi], 'VariableNames', strcat(s.state, {'_mid', '_lo', '_hi'}))]; %#ok<AGROW>
    L = [L, {head('mid', s.name), head('lo', s.name), head('hi', s.name)}]; %#ok<AGROW>
    U = [U, {'°C', '°C', '°C'}]; %#ok<AGROW>
    if strcmp(s.state, A.steady(A.hot).state)
        T.([s.state '_most']) = A.most;
        L{end + 1} = head('most', s.name); %#ok<AGROW>
        U{end + 1} = '°C'; %#ok<AGROW>
    end
end
D = gbd.report.dataset('thermal_temperatures', head('temperatures'), head('temperatures_note'), T, 'Labels', L, 'Units', U);

q = A.item;
if ~isempty(q)
    kind = arrayfun(@(k) say(['thermal_check_' strrep(k.kind, 'seat', 'liner')]), q(:), 'UniformOutput', false);
    mid = arrayfun(@(k) k.mid.value, q(:));
    worst = arrayfun(@(k) k.bad.value, q(:));
    range = cat(1, q.range);
    best = range(:, 1);                     % the other end of the range
    best(best == worst) = range(best == worst, 2);
    limit = arrayfun(@(k) k.bad.limit, q(:));
    unit = arrayfun(@(k) k.bad.unit, q(:), 'UniformOutput', false);
    when = arrayfun(@(k) k.when, q(:), 'UniformOutput', false);
    T = table(kind, pair(cat(1, q.name)), mid, best, worst, limit, unit, when);
    D(end + 1) = gbd.report.dataset('thermal_clearances', head('clearances'), head('clearances_note'), T, 'Labels', ...
        {head('what'), head('place'), head('value_mid'), head('value_best'), head('value_worst'), head('limit'), head('unit'), head('when')}, ...
        'Units', repmat({''}, 1, 8));
end

T = array2table([A.start.t / 60, A.start.T], 'VariableNames', [{'t'}, compose('node%d', 1:numel(M.N.id))]);
L = [{head('time')}, num2cell(M.label, 2).'];
D(end + 1) = gbd.report.dataset('thermal_start', head('start'), head('start_note'), T, 'Labels', L, 'Units', ...
    [{'min'}, repmat({'°C'}, 1, numel(M.N.id))]);

s = A.steady(1);
drawn = all(isfinite(M.place), 2);
T = [table(pair(M.label(drawn, :)), 'VariableNames', {'place'}), array2table([M.place(drawn, :), s.mid(drawn)])];
column = @(c) say(['thermal_col_' c]);
D(end + 1) = gbd.report.dataset('thermal_section', say('thermal_fig_map_title', s.name), head('section_note'), T, ...
    'Origin', 'drawn', 'Units', [{'–'}, repmat({'mm'}, 1, 5), {'°C'}], 'Labels', {head('place'), column('y_mm'), ...
    column('r0_mm'), column('r1_mm'), column('z0_mm'), column('z1_mm'), head('mid', s.name)});
end
