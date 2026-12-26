function [B, D] = package(items, last)
%PACKAGE The report and the data of the page of the production package.
%   [B, D] = gbd.report.pages.package(items, last) for what a package would hold now
%   (gbd.prod.packageItems) and the last one written (gbd.prod.writePackage, [] for none):
%   every kind of output with its folder and what becomes of it; of a written package its
%   list, file by file, as well.

G = gbd.prod.packageItems();
C = cell(numel(G), 3);
gone = false(1, numel(G));
for k = 1:numel(G)
    mine = items(strcmp({items.group}, G(k).id));
    some = cellfun(@isempty, {mine.skip_tr});
    gone(k) = ~any(some);
    text = word('files', nnz(some));
    if gone(k)
        text = cellfun(@(f) strjoin(unique({mine.(f)}, 'stable'), ' '), {'skip_tr', 'skip_en'}, 'UniformOutput', false);
    elseif strcmp(G(k).id, 'scripts')
        text = both('package_files_scripts');
    end
    C(k, :) = {both(['package_group_' G(k).id]), G(k).folder, text};
end
lead = word('package_lead', numel(G) - nnz(gone), nnz(gone));
if ~isempty(last)
    lead = word('package_lead_written', nnz(strcmp({last.rows.state}, 'written')), nnz(strcmp({last.rows.state}, 'skipped')));
end
B = start('reports.package', lead, '', {word('package_purpose')});
B = gbd.report.doc.add(B, 'inputs', paragraph('from_result'));
B = gbd.report.doc.add(B, 'method', said('package_method'));
[b, D] = listed('package_contents', word('package_title'), word('package_note'), ...
    {both('package_col_content'), both('package_col_folder'), both('package_col_files')}, C, 'Widths', [32 14 54]);
B = gbd.report.doc.add(B, 'results', b);
if ~isempty(last)
    R = last.rows;
    F = cell(numel(R), 5);
    for k = 1:numel(R)
        bytes = R(k).bytes;
        if isempty(bytes) || isnan(bytes)
            bytes = [];
        end
        states = {'package_state_size', 'package_state_gone'};
        F(k, :) = {R(k).folder, R(k).file, bytes, both(states{1 + strcmp(R(k).state, 'skipped')}), ...
            {R(k).reason_tr, R(k).reason_en}};
    end
    [~, D(2)] = listed('package_files', word('package_files_title'), word('package_files_note'), ...
        {both('package_col_folder'), word('col_file'), word('col_bytes'), both('production_col_state'), ...
        both('production_col_reason')}, F);
end
B = gbd.report.doc.add(B, 'figures', {}, word('no_figures'));
B = gbd.report.doc.add(B, 'checks', {}, word('package_checks'));
B = gbd.report.doc.add(B, 'limits', gbd.report.doc.text(gbd.ui.str('production_disclaimer', 'tr'), ...
    gbd.ui.str('production_disclaimer', 'en')));
end

function t = word(key, varargin)
t = gbd.calc.shared.say(['prodreport_' key], varargin{:});
end

function b = said(key, varargin)
t = word(key, varargin{:});
b = gbd.report.doc.text(t{:});
end
