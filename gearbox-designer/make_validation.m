function [V, T] = make_validation()
%MAKE_VALIDATION Validates the app against the published gearboxes and writes the record.
%   make_validation()
%   [V, T] = make_validation()     V the rows written to data/validation.csv, T their
%                                  summary (gbd.validate.summary)
%
%   Runs the validation of every example with published gear data (gbd.validate.run, in
%   the order of data/gearboxes.csv): the free and the forced run of the PT6A, the
%   T56-A-1 and the CT7-9 (six runs) and the stage-level check of the first stage of the
%   PT6 turboshaft (pt6_ts1), then one part against an earlier detailed calculation
%   (gbd.validate.earlierCarrier, which needs the PDE Toolbox), and writes
%     data/validation.csv   every row, columns example;arch;run;stage;quantity;published;
%                           app;unit;deviation_pct;pass;source;source_en, numbers by
%                           sprintf('%.10g') with a decimal point, an empty cell for NaN
%     data/labels.csv       one row per architecture of the catalog, arch;label;basis_tr;
%                           basis_en: 'validated' when at least one example passes both
%                           runs (its free and its forced verdict 1) without a limit set
%                           more loosely than the default, else 'experimental'
%                           (gbd.validate.labels)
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
V = [vertcat(parts{:}); gbd.validate.earlierCarrier()];
gbd.io.writeAtomic(fullfile(root, 'data', 'validation.csv'), validationText(V));
gbd.io.writeAtomic(fullfile(root, 'data', 'labels.csv'), labelText(gbd.validate.labels(V)));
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

function txt = labelText(L)
% The labels L (gbd.validate.labels) as CSV text.
lines = "arch;label;basis_tr;basis_en";
for k = 1:height(L)
    lines(end + 1) = strjoin([L.arch(k), L.label(k), field(L.basis_tr(k)), field(L.basis_en(k))], ';'); %#ok<AGROW>
end
txt = [char(strjoin(lines, newline)) newline];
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
