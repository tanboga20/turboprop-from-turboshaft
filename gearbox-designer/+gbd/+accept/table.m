function [T, D] = table(M, lang)
%TABLE The result of a library run as two tables in the words of a language.
%   [T, D] = gbd.accept.table(M, lang), M a result of gbd.accept.run, lang 'tr' or 'en'.
%     T   one row per design: engine, arrangement (code of the architecture, '–' without a
%         design), then one column per step, its id with '_' for '.', with the word of the
%         state (accept_state_<state>)
%     D   one row per step of each design and one per entry of the step: engine, arrangement,
%         step, entry ('' for the step itself), state, seconds (NaN for an entry and for a
%         step that was not run), reason, where (the place of an error in the app)
%   Texts are strings; Properties.VariableDescriptions holds the headings in lang.

word = @(key) string(gbd.ui.str(['accept_' key], lang));
rows = M.rows;
S = M.steps;
X = strings(numel(rows), 2 + numel(S));
for j = 1:numel(rows)
    X(j, 1:2) = [string(rows(j).(['name_' lang])), arrangementOf(rows(j))];
    for k = 1:numel(S)
        X(j, 2 + k) = word(['state_' rows(j).results(k).state]);
    end
end
T = array2table(X, 'VariableNames', [{'engine', 'arrangement'}, strrep({S.id}, '.', '_')]);
T.Properties.VariableDescriptions = [{char(word('col_engine')), char(word('col_arrangement'))}, ...
    {S.(['title_' lang])}];

C = cell(0, 8);
for r = reshape(rows, 1, [])
    for k = 1:numel(S)
        x = r.results(k);
        seconds = x.seconds;
        if ~isempty(x.cause)
            seconds = NaN;
        end
        head = {string(r.(['name_' lang])), arrangementOf(r), string(S(k).(['title_' lang]))};
        C(end + 1, :) = [head, {"", word(['state_' x.state]), seconds, string(x.(['reason_' lang])), ...
            string(x.where)}]; %#ok<AGROW>
        for i = x.items
            C(end + 1, :) = [head, {string(i.(['label_' lang])), word(['state_' i.state]), NaN, ...
                string(i.(['reason_' lang])), ""}]; %#ok<AGROW>
        end
    end
end
names = {'engine', 'arrangement', 'step', 'entry', 'state', 'seconds', 'reason', 'where'};
D = cell2table(C, 'VariableNames', names);
D.Properties.VariableDescriptions = cellfun(@(n) gbd.ui.str(['accept_col_' n], lang), names, 'UniformOutput', false);
end

function s = arrangementOf(r)
s = "–";
if ~isempty(r.arch)
    s = string(r.arch);
end
end
