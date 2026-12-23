function [V, T] = make_validation()
%MAKE_VALIDATION Validates the app against the published gearboxes and writes the record.
%   make_validation()
%   [V, T] = make_validation()     V the rows written to data/validation.csv, T their
%                                  summary (gbd.validate.summary)
%
%   Runs the validation of every example with published gear data (gbd.validate.run, in
%   the order of data/gearboxes.csv): the free and the forced run of the PT6A, the
%   T56-A-1 and the CT7-9 (six runs) and the stage-level check of the first stage of the
%   PT6 turboshaft (pt6_ts1), and writes
%     data/validation.csv   every row, columns example;arch;run;stage;quantity;published;
%                           app;unit;deviation_pct;pass;source;source_en, numbers by
%                           sprintf('%.10g') with a decimal point, an empty cell for NaN
%     data/labels.csv       one row per architecture of the catalog, arch;label;basis_tr;
%                           basis_en: 'validated' when at least one example passes both
%                           runs (its free and its forced verdict 1) without a limit set
%                           more loosely than the default (gbd.validate.loosened), else
%                           'experimental'
%   The basis of a label names each example of the architecture and how its two runs
%   ended (the sources of their verdict rows), and the notes that belong to an example:
%   that the planet count of the T56 is an inference from a patent (US 2,936,655); for
%   the PT6A that it runs with plain planet bearings, as the real one does, and with an oil
%   outlet limit that is an assumption, and that its published module of 1.323 mm is not in the module series
%   of the app; and when a free run ranked the architecture among fewer than three
%   ranked, that its place among the first two follows from that alone. An architecture
%   without an example says so, and an architecture of a stage-level check says that it
%   gives no label, naming the case (its dictionary name, val_case_<id>). The published
%   tooth data of the PT6A and of the T56-A-1 were expected to validate M2 and M1; when
%   the runs do not, the basis ends by saying so; when they do, but only behind a limit the
%   example loosens, it says that instead. The record holds what the runs
%   give: an example that gives no design is recorded so (its 'design' row), nothing is
%   changed to make it pass. The app reads the labels (gbd.arch.label) and never runs the
%   validation itself; the HTML report shows the rows of the architecture it shows.
%   At its end it prints the summary: per example and quantity, how many values were
%   compared, the largest deviation, the band and how many passed.
%   Run it from the repository root after gbd_setup; it takes a few minutes.

root = fileparts(mfilename('fullpath'));
G = gbd.lib.gearboxes();
ids = unique(G.example, 'stable');
parts = cell(numel(ids), 1);
for k = 1:numel(ids)
    fprintf('%s\n', ids(k));
    parts{k} = gbd.validate.run(ids(k));
end
V = vertcat(parts{:});
gbd.io.writeAtomic(fullfile(root, 'data', 'validation.csv'), validationText(V));
gbd.io.writeAtomic(fullfile(root, 'data', 'labels.csv'), labelText(V));
T = gbd.validate.summary(V);
disp(T);
end

function txt = validationText(V)
% The record as the text of data/validation.csv.
names = V.Properties.VariableNames;
lines = cell(height(V) + 1, 1);
lines{1} = strjoin(names, ';');
for k = 1:height(V)
    cells = cell(1, numel(names));
    for j = 1:numel(names)
        x = V.(names{j})(k);
        if isnumeric(x)
            cells{j} = number(x);
        else
            cells{j} = field(x);
        end
    end
    lines{k + 1} = strjoin(cells, ';');
end
txt = [strjoin(lines, newline) newline];
end

function txt = labelText(V)
% The labels of the architectures of the catalog as the text of data/labels.csv.
T = gbd.ui.str('tr');
N = gbd.ui.str('en');
E = gbd.lib.examples();
notes = struct('t56_a1', {{'val_src_t56_planets'}}, 'pt6a_1971', {{'val_note_pt6a_bearing', 'val_note_pt6a_module'}});
% the architectures the published tooth data of a real example were expected to
% validate: M2 by the PT6A, M1 by the T56-A-1 (its planet count from a patent); a basis
% says so only when the runs did not
expected = {'M1', 'M2'};
lines = {'arch;label;basis_tr;basis_en'};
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
            word(forced, T, forced.source == T.val_no_stage_ratio), forced.source); %#ok<AGROW>
        en{end + 1} = sprintf(N.val_basis_example, name('en'), word(free, N, false), free.source_en, ...
            word(forced, N, forced.source == T.val_no_stage_ratio), forced.source_en); %#ok<AGROW>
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
    lines{end + 1} = strjoin({code{1}, label, field(strjoin(tr, ' ')), field(strjoin(en, ' '))}, ';'); %#ok<AGROW>
end
txt = [strjoin(lines, newline) newline];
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

function s = number(x)
% A number of the record: ten significant digits and a decimal point; '' for NaN.
s = '';
if ~isnan(x)
    s = sprintf('%.10g', x);
end
end

function s = field(x)
% A text cell: double-quoted when it holds ';' or '"' (a '"' then written twice).
s = char(x);
if any(s == ';' | s == '"')
    s = ['"' strrep(s, '"', '""') '"'];
end
end
