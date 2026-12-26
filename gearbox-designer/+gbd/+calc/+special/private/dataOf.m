function D = dataOf(items, dry, M)
%DATAOF The numbers of the special cases page for Excel and CSV.
%   D = dataOf(items, dry, M) is a list of gbd.report.dataset: every safety factor of every case
%   (gbd.calc.special.item), and the temperatures of the run without oil with the clearances
%   (dry of gbd.calc.special.oilLoss, M its network) as long as the drawings follow it, when there
%   is one.

head = @(key, varargin) gbd.calc.shared.say(['special_data_' key], varargin{:});
say = @(key) gbd.calc.shared.say(['special_' key]);
D = [];
if ~isempty(items)
    T = table(arrayfun(@(q) say(['case_' q.id]), items(:), 'UniformOutput', false), arrayfun(@(q) q.name, items(:), ...
        'UniformOutput', false), arrayfun(@(q) say(['what_' q.what]), items(:), 'UniformOutput', false), ...
        [items.value].', [items.need].', [items.ratio].');
    D = [D, gbd.report.dataset('special_cases', head('cases'), head('cases_note'), T, 'Labels', {head('case'), ...
        head('part'), head('what'), head('value'), head('need'), head('ratio')}, 'Units', repmat({'–'}, 1, 6))];
end
if ~isempty(dry)
    pick = [1:15:min(301, numel(dry.t)), 302:30:numel(dry.t)];
    pick = pick(dry.t(pick) <= shown(dry));
    T = array2table([dry.t(pick), dry.T(pick, :)], 'VariableNames', [{'t'}, compose('node%d', 1:numel(M.N.id))]);
    D = [D, gbd.report.dataset('special_dry', head('dry'), head('dry_note'), T, 'Labels', ...
        [{head('time')}, num2cell(M.label, 2).'], 'Units', [{'min'}, repmat({'°C'}, 1, numel(M.N.id))])];
    if ~isempty(dry.play)
        T = array2table([dry.t(pick), dry.play(pick, :)], 'VariableNames', [{'t'}, compose('play%d', 1:size(dry.play, 2))]);
        D = [D, gbd.report.dataset('special_play', head('play'), head('play_note'), T, 'Labels', ...
            [{head('time')}, num2cell(dry.play_name, 2).'], 'Units', [{'min'}, repmat({'µm'}, 1, size(dry.play, 2))])];
    end
end
end
