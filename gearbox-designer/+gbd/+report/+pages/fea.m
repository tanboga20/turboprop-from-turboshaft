function [B, D] = fea(G)
%FEA The report of the page of FEA results: the analyses of one gearbox.
%   [B, D] = gbd.report.pages.fea(G) for the gearbox G the page shows
%   (gbd.tools.design.FeaPage.gearbox): how its analyses ended, which value decided in each
%   calculation and its limit, the drawing of each calculation and, at the end, every check.
%   What has not been calculated is named. D is the same as data sets.
%   G has the fields name {tr, en}, arch, mass [kg], ratio, compared {tr, en} (why the layout
%   is shown for comparison only, '' otherwise), cases and found, per analysis its
%   calculations (gbd.fea.casesOf) and their results, [] for one not made.

[K, A, F] = deal(cell(0, 6), cell(0, 7), {});
[missing, why] = deal(cell(0, 2));
states = {};
for a = gbd.fea.analyses()
    name = gbd.calc.shared.say(['fea_name_' a.id]);
    for k = 1:numel(G.cases.(a.id))
        c = G.cases.(a.id)(k);
        r = G.found.(a.id){k};
        label = plain({c.label_tr, c.label_en});
        if isempty(r)
            missing(end + 1, :) = {name, label}; %#ok<AGROW>
            continue
        end
        V = gbd.fea.verdict(r);
        states{end + 1} = V.state; %#ok<AGROW>
        K(end + 1, :) = {name, label, plain({V.check.label_tr, V.check.label_en}), quantity(r, V.check, 'value'), ...
            limitOf(r, V), word(V.state)}; %#ok<AGROW>
        for q = reshape(r.out.checks, 1, [])
            one = gbd.fea.verdict(setfield(r, 'out', 'checks', q), false); %#ok<SFLD>
            A(end + 1, :) = {name, label, plain({q.label_tr, q.label_en}), quantity(r, q, 'value'), limitOf(r, one), ...
                word(q.state), plain({q.reason_tr, q.reason_en})}; %#ok<AGROW>
            if strcmp(q.state, 'not_evaluated')
                reason = gbd.fea.unknown(r);
                if isempty(reason{1})
                    reason = {q.reason_tr, q.reason_en};
                end
                why(end + 1, :) = {joined(joined(name, ', ', label), ', ', plain({q.label_tr, q.label_en})), ...
                    plain(reason)}; %#ok<AGROW>
            end
        end
        if ~isempty(r.picture)
            meaning = plain({V.meaning_tr, V.meaning_en});
            F{end + 1} = gbd.report.doc.figure(@(lang) file(r.picture.(lang)), joined(name, ': ', label), meaning); %#ok<AGROW>
        end
    end
end
n = @(state) nnz(strcmp(states, state));
overall = 'pass';
if n('finding') > 0
    overall = 'finding';
elseif n('not_evaluated') > 0
    overall = 'not_evaluated';
end
B = start('design.fea', say('fea_lead', G.name, numel(states), n('pass'), n('finding'), n('not_evaluated')), overall, ...
    {say('fea_purpose_1'), say('fea_purpose_2')});
B = gbd.report.doc.add(B, 'inputs', paragraph('fea_inputs', G.name, G.mass, G.ratio));
if ~isempty(G.compared{1})
    B = gbd.report.doc.add(B, 'inputs', paragraph('fea_compared', plain(G.compared)));
end
about = gbd.fea.analyses();
B = gbd.report.doc.add(B, 'method', paragraph('fea_method'));
for a = about(cellfun(@(id) ~isempty(G.cases.(id)), {about.id}))
    t = joined(gbd.calc.shared.say(['fea_name_' a.id]), ': ', gbd.calc.shared.say(['fea_what_' a.id]));
    B = gbd.report.doc.add(B, 'method', gbd.report.doc.text(t{:}));
end
heads = {say('col_analysis'), say('col_part'), say('col_check'), say('col_value'), say('col_limit'), say('col_state')};
[b, D] = listed('fea_results', say('fea_title'), say('fea_note'), heads, K, 'Widths', [16 20 26 13 13 12]);
B = gbd.report.doc.add(B, 'results', {paragraph('fea_results'), b});
if ~isempty(F)
    B = gbd.report.doc.add(B, 'figures', F);
end
B = gbd.report.doc.add(B, 'limits', paragraph('fea_limits'));
if ~isempty(why)
    [b, d] = listed('fea_open', say('fea_open_title'), say('fea_open_note'), {say('col_check'), say('col_why')}, why, ...
        'Widths', [40 60]);
    B = gbd.report.doc.add(B, 'limits', b);
    D(end + 1) = d;
end
if ~isempty(missing)
    [b, d] = listed('fea_missing', say('fea_missing_title'), say('fea_missing_note'), {say('col_analysis'), ...
        say('col_part')}, missing, 'Widths', [40 60]);
    B = gbd.report.doc.add(B, 'limits', b);
    D(end + 1) = d;
end
[b, d] = listed('fea_checks', say('fea_checks_title'), say('fea_checks_note'), [heads, {say('col_note')}], A, ...
    'Widths', [12 15 20 10 11 10 22]);
B = gbd.report.doc.add(B, 'appendix', b);
D(end + 1) = d;
B = gbd.report.doc.add(B, 'sources', paragraph('fea_source'));
end

function t = quantity(r, c, field)
% A value of a check with its unit; a dash when the check has none.
t = {'–', '–'};
langs = {'tr', 'en'};
if isempty(c.(field)) || isnan(c.(field))
    return
end
for j = 1:2
    t{j} = gbd.ui.valueText(c.(field), langs{j}, 'Cause', gbd.ui.resultCause(r.out), 'Unit', c.unit, 'Significant', 4);
end
end

function t = limitOf(r, V)
% The limit of a check with the side its value must stay on.
t = quantity(r, V.check, 'limit');
if ~strcmp(t{1}, '–') && isfinite(V.use)
    sign = '≤ ';
    if V.atLeast
        sign = '≥ ';
    end
    t = strcat({sign}, t);
end
end

function t = word(state)
t = {gbd.ui.stateWord(state, 'tr'), gbd.ui.stateWord(state, 'en')};
end

function t = plain(t)
t = cellfun(@(s) gbd.ui.prose(s, 'plain'), t, 'UniformOutput', false);
end

function t = joined(a, between, b)
t = {[a{1} between b{1}], [a{2} between b{2}]};
end

function name = file(q)
% The picture as a file; the report deletes it after reading.
name = [tempname '.png'];
fid = fopen(name, 'w');
fwrite(fid, q.png);
fclose(fid);
end
