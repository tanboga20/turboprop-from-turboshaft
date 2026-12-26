function files = writeBatchReport(B, folder, name, lang)
%WRITEBATCHREPORT The report of a CATIA job as a CSV file and an Excel workbook.
%   files = gbd.cad.writeBatchReport(B, folder, name, lang) writes B (gbd.cad.batchReport)
%   to <name>.csv and <name>.xlsx in folder, in the language lang ('tr' or 'en'), and
%   returns both paths {csv, xlsx}. Files of that name are kept: the new ones then take
%   <name>-01, <name>-02, ... together.
%
%   The CSV (gbd.io.writeCsv) and the sheet Betikler / Scripts hold one row per script:
%   its place, part number, part, file, state (Başarılı, Kısmen, Atlandı, Hata), time [s],
%   last step, features and references planned and created, difference of the volume [%],
%   mass from the volume of CATIA [kg] and the reason. The sheet Özet / Summary, the first,
%   has the number of scripts per state, the time of all runs and the line of the
%   comparison. Numbers are number cells, an unknown one is an empty cell.
%   Errors: gbd:ui:lang for another language, gbd:io:write when a file cannot be written.

t = @(key) gbd.ui.str(['cadbatch_' key], lang);
heads = {'no', 'part_no', 'part', 'file', 'state', 'seconds', 'step', 'planned', 'created', ...
    'volume', 'mass', 'reason'};
table = cell(numel(B.rows) + 1, numel(heads));
table(1, :) = cellfun(@(h) t(['col_' h]), heads, 'UniformOutput', false);
for k = 1:numel(B.rows)
    r = B.rows(k);
    table(k + 1, :) = {k, r.partNo, r.(['name_' lang]), r.file, t(['state_' r.state]), known(r.seconds), ...
        r.step, known(r.planned), known(r.created), known(100 * r.volume_rel), known(r.mass_cad_kg), ...
        r.(['reason_' lang])};
end
summary = {t('title'), []};
for s = {'done', 'partial', 'skipped', 'error', 'total'}
    summary(end + 1, :) = {t(['state_' s{1}]), B.counts.(s{1})}; %#ok<AGROW>
end
summary(end + 1, :) = {t('col_seconds'), B.seconds};
if ~isempty(B.(['planned_' lang]))
    summary(end + 1, :) = {B.(['planned_' lang]), []};
end

files = strcat(fullfile(char(folder), char(name)), {'.csv', '.xlsx'});
n = 0;
while any(cellfun(@isfile, files))
    n = n + 1;
    files = strcat(fullfile(char(folder), sprintf('%s-%02d', char(name), n)), {'.csv', '.xlsx'});
end
gbd.io.writeCsv(files{1}, table, lang);
gbd.io.writeAtomic(files{2}, @(tmp) writeSheets(tmp, {t('sheet_summary'), t('sheet_scripts')}, {summary, table}));
end

function c = known(x)
% A number for a cell, [] when it is not known.
c = x;
if isnan(x)
    c = [];
end
end

function writeSheets(file, names, cells)
for k = 1:numel(names)
    writecell(cells{k}, file, 'Sheet', names{k}, 'UseExcel', false);
end
end
