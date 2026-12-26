function [B, D] = validation(V)
%VALIDATION The report and the data of the comparison with real gearboxes.
%   [B, D] = gbd.report.pages.validation(V) for the rows V of data/validation.csv
%   (gbd.lib.readLibrary, as the page of the tool reads them): per gearbox and quantity the
%   largest difference and whether it stays in its band, then every value compared, and the
%   comparison of the temperatures with a measurement (gbd.validate.temperatures), the scuffing
%   check on gears whose scuffing is known (gbd.validate.scuffing) and the checks of the tooth
%   calculations (gbd.validate.teeth).

S = gbd.validate.summary(V);
scored = S(S.scored, :);
failed = nnz(scored.passed < scored.n);
if failed == 0
    B = start('design.validation', say('val_lead_good', sum(scored.n), numel(unique(V.example))), 'pass', ...
        {say('val_purpose_1'), say('val_purpose_2')});
else
    B = start('design.validation', say('val_lead_finding', sum(scored.n), sum(scored.passed), ...
        sum(scored.n - scored.passed)), 'finding', ...
        {say('val_purpose_1'), say('val_purpose_2')});
end
C = cell(height(S), 6);
for k = 1:height(S)
    r = S(k, :);
    passed = {'–', '–'};
    if r.scored
        passed = repmat({sprintf('%d / %d', r.passed, r.n)}, 1, 2);
    end
    C(k, :) = {exampleName(r.example), word('design_valq_', r.quantity), r.n, known(r.worst_pct), known(r.band_pct), passed};
end
heads = @(c) cellfun(@(k) both(['design_val_col_' k]), c, 'UniformOutput', false);
[b, D] = listed('validation_summary', say('val_summary_title'), say('val_summary_note'), ...
    heads({'example', 'quantity', 'count', 'worst', 'band', 'passed'}), C, 'Widths', [34 22 12 12 10 10]);
B = gbd.report.doc.add(B, 'inputs', paragraph('val_inputs'));
B = gbd.report.doc.add(B, 'method', {paragraph('val_method_1'), paragraph('val_method_2'), paragraph('val_method_3')});
B = gbd.report.doc.add(B, 'results', b);
C = cell(height(V), 10);
for k = 1:height(V)
    r = V(k, :);
    state = {'–', '–'};
    if ~isnan(r.pass)
        names = {'finding', 'pass'};
        state = both(['page_state_' names{1 + (r.pass == 1)}]);
    end
    C(k, :) = {exampleName(r.example), textOf(r.arch), word('design_valrun_', r.run), known(r.stage), ...
        word('design_valq_', r.quantity), known(r.published), known(r.app), textOf(r.unit), known(r.deviation_pct), state};
end
cols = {'example', 'arch', 'run', 'stage', 'quantity', 'published', 'app', 'unit', 'deviation', 'pass'};
[b, d] = listed('validation_rows', say('val_rows_title'), say('val_rows_note'), heads(cols), C);
b.W(1).type = 'group';
B = gbd.report.doc.add(B, 'results', b);
D(end + 1) = d;
H = gbd.validate.temperatures();
for k = 1:numel(H.intro)
    B = gbd.report.doc.add(B, 'results', gbd.report.doc.text(H.intro{k}{:}));
end
[b, D(end + 1)] = listed('validation_temperatures', H.title, H.note, H.heads, H.rows);
B = gbd.report.doc.add(B, 'results', b);
[b, D(end + 1)] = listed('validation_temperature_effects', H.effect_title, H.effect_intro, H.effect_heads, H.effects, ...
    'Widths', [28 14 58]);
B = gbd.report.doc.add(B, 'results', b);
S = gbd.validate.scuffing();
[b, D(end + 1)] = listed('validation_scuffing', S.title, S.intro, S.heads, S.rows, 'Widths', [17 11 12 10 10 8 11 21]);
B = gbd.report.doc.add(B, 'results', b);
L = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data', 'labels.csv'), {});
C = cell(height(L), 3);
for k = 1:height(L)
    x = gbd.arch.label(char(L.arch(k)));
    C(k, :) = {char(L.arch(k)), both(['arch_label_' x.label]), {gbd.ui.prose(x.basis_tr, 'plain'), gbd.ui.prose(x.basis_en, 'plain')}};
end
b = listed('x', say('val_labels_title'), {'', ''}, heads({'arch', 'label', 'basis'}), C, 'Widths', [10 20 70]);
B = gbd.report.doc.add(B, 'limits', {paragraph('val_limits'), b});
H = gbd.validate.teeth();
for part = {'film', 'fracture'}
    h = H.(part{1});
    for k = 1:numel(h.intro)
        B = gbd.report.doc.add(B, 'results', gbd.report.doc.text(h.intro{k}{:}));
    end
    note = vertcat(h.intro{:});             % the data file says what the page says above its table
    [b, D(end + 1)] = listed(['validation_' part{1}], h.title, {strjoin(note(:, 1), ' '), strjoin(note(:, 2), ' ')}, ... %#ok<AGROW>
        h.heads, h.rows, 'Widths', [36 14 12 12 14 12]);
    B = gbd.report.doc.add(B, 'results', b);
end
u = unique(V(:, {'source', 'source_en'}), 'stable');
u = u(~ismissing(u.source) & strlength(u.source) > 0, :);
plain = @(s) cellfun(@(t) gbd.ui.prose(t, 'plain'), cellstr(s), 'UniformOutput', false);
B = gbd.report.doc.add(B, 'sources', gbd.report.doc.text(plain(u.source), plain(u.source_en)));
end

function t = exampleName(id)
% The name of an example of the library in both languages.
E = gbd.lib.examples();
t = {'', ''};
langs = {'tr', 'en'};
for j = 1:2
    v = E.value(E.example == id & E.param == "name_" + langs{j});
    if ~isempty(v)
        t{j} = char(v(1));
    end
end
if isempty(t{1})
    t = word('design_valex_', id);
end
end

function t = word(prefix, v)
% The dictionary words of a value; the value itself without a row.
key = [prefix char(v)];
t = repmat({strrep(char(v), '_', ' ')}, 1, 2);
if isvarname(key) && isfield(gbd.ui.str('tr'), key)
    t = both(key);
end
end

function x = known(x)
if isnan(x)
    x = [];
end
end

function s = textOf(v)
s = '';
if ~ismissing(v)
    s = char(v);
end
end
