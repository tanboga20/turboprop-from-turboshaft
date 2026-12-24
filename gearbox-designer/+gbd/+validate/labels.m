function L = labels(V)
%LABELS The label of every arrangement and what it rests on, from the validation record.
%   L = gbd.validate.labels(V)
%
%   V holds rows of the validation (gbd.validate.run). L is a table with one row per
%   architecture of the catalog, the columns of data/labels.csv: arch, label, basis_tr and
%   basis_en. The label is 'validated' when at least one example of the architecture passes
%   both runs (its free and its forced verdict 1) without a limit set more loosely than the
%   default (gbd.validate.loosened), else 'experimental'. The forced run has the published
%   number of planets given; what the app would choose itself (run 'choice') takes no part.
%   The basis names each example and how its two runs ended (the sources of their verdict
%   rows), and the notes that belong to an example.

T = gbd.ui.str('tr');
N = gbd.ui.str('en');
E = gbd.lib.examples();
notes = struct('t56_a1', {{'val_src_t56_planets', 'val_note_t56_layout'}}, 'pt6a_1971', {{'val_note_pt6a_bearing', 'val_note_pt6a_module'}});
% the architectures the published tooth data of a real example were expected to
% validate: M2 by the PT6A, M1 by the T56-A-1 (its planet count from a patent); a basis
% says so only when the runs did not
expected = {'M1', 'M2'};
L = table('Size', [0 4], 'VariableTypes', repmat({'string'}, 1, 4), ...
    'VariableNames', {'arch', 'label', 'basis_tr', 'basis_en'});
for code = {gbd.arch.catalog().code}
    mine = V(V.arch == code{1}, :);
    [tr, en] = deal({});
    label = 'experimental';
    held = false;                       % an example passes, but only behind its own limit
    for e = unique(mine.example(mine.run ~= "partial"), 'stable')'
        R = mine(mine.example == e, :);
        verdict = @(run) R(R.run == run & R.quantity == "verdict", :);
        free = verdict("free");
        forced = verdict("forced");
        loose = gbd.validate.loosened(e);
        passed = free.pass == 1 && forced.pass == 1;
        if passed && isempty(loose)
            label = 'validated';
        end
        name = @(lang) char(E.value(E.example == e & E.param == "name_" + lang));
        tr{end + 1} = sprintf(T.val_basis_example, name('tr'), word(free, T, false), free.source, ...
            word(forced, T, startsWith(forced.source, T.val_no_stage_ratio)), forced.source); %#ok<AGROW>
        en{end + 1} = sprintf(N.val_basis_example, name('en'), word(free, N, false), free.source_en, ...
            word(forced, N, startsWith(forced.source, T.val_no_stage_ratio)), forced.source_en); %#ok<AGROW>
        if passed && ~isempty(loose)            % it passes, but only behind its own limit
            held = true;
            tr{end + 1} = sprintf(T.val_basis_loosened, strjoin({loose.label_tr}, '”, “')); %#ok<AGROW>
            en{end + 1} = sprintf(N.val_basis_loosened, strjoin({loose.label_en}, '”, “')); %#ok<AGROW>
        end
        n = R.app(R.run == "free" & R.quantity == "n_ranked");
        rank = R.app(R.run == "free" & R.quantity == "rank");
        if isscalar(n) && n < 3 && isscalar(rank) && ~isnan(rank)    % ranked: its place follows
            tr{end + 1} = sprintf(T.val_basis_few, n); %#ok<AGROW>
            en{end + 1} = sprintf(N.val_basis_few, n); %#ok<AGROW>
        end
        if isfield(notes, char(e))
            tr = [tr, cellfun(@(id) T.(id), notes.(char(e)), 'UniformOutput', false)]; %#ok<AGROW>
            en = [en, cellfun(@(id) N.(id), notes.(char(e)), 'UniformOutput', false)]; %#ok<AGROW>
        end
    end
    if isempty(tr)
        [tr, en] = deal({T.val_basis_none}, {N.val_basis_none});
    end
    for e = unique(mine.example(mine.run == "partial"), 'stable')'
        tr{end + 1} = sprintf(T.val_basis_stage, T.(['val_case_' char(e)])); %#ok<AGROW>
        en{end + 1} = sprintf(N.val_basis_stage, N.(['val_case_' char(e)])); %#ok<AGROW>
    end
    if ismember(code{1}, expected) && ~strcmp(label, 'validated') && ~held
        tr{end + 1} = T.val_basis_expected_differs; %#ok<AGROW>
        en{end + 1} = N.val_basis_expected_differs; %#ok<AGROW>
    end
    L(end + 1, :) = {string(code{1}), string(label), string(strjoin(tr, ' ')), string(strjoin(en, ' '))}; %#ok<AGROW>
end
end

function s = word(verdict, T, open)
% The word of a verdict: passed or failed, or not evaluated when nothing could be compared
% (open): no stage ratio of the gearbox is published.
s = T.val_fail;
if verdict.pass == 1
    s = T.val_pass;
elseif open
    s = T.val_open;
end
end
