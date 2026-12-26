function e = step(id, tex, inputs, rows, checks, method, design, meaning, note)
%STEP One calculation step of the accessory gearbox as a trace entry.
%   e = step(id, tex, inputs, rows, checks, method, design, meaning, note)
%
%   id is the name after 'agb.'; its texts are the rows agbstep_<id>_* of data/strings/
%   agbstep.csv: title, purpose, ref, next, and assume_1, assume_2, ... tex is the formula,
%   inputs the nx4 and rows the nx3 cells of gbd.trace.inTable and outTable, checks those of
%   gbd.trace.check. method is a cell of {key, relation}: the text agbstep_<id>_<key> with the
%   relation in trace symbols on the line below it ('' for none). design holds the items of
%   gbd.trace.guideCalc as {key, line, line, ...}, their labels agbstep_<id>_<key>. meaning
%   is a cell of texts {tr, en}; the margins of the checks are added to it. note is {tr, en}
%   or [].

langs = {'tr', 'en'};
text = @(name) gbd.calc.shared.say(['agbstep_' id '_' name]);
known = fieldnames(gbd.ui.str('tr'));
many = @(name) known(startsWith(known, ['agbstep_' id '_' name '_']));
inT = gbd.trace.inTable(inputs);
outT = gbd.trace.outTable(rows);
G = cell(1, 2);
for j = 1:2
    lang = langs{j};
    m = cell(1, 0);
    for q = method
        t = text(q{1}{1});
        t = t{j};
        if ~isempty(q{1}{2})
            t = [t newline relation(q{1}{2}, lang)]; %#ok<AGROW>
        end
        m{end + 1} = t; %#ok<AGROW>
    end
    V = gbd.trace.guideValues(inT, outT);
    items = cell(1, 0);
    for q = design
        items{end + 1} = [text(q{1}{1}), q{1}(2:end)]; %#ok<AGROW>
    end
    d = gbd.trace.guideCalc(V, items, lang);
    s = cellfun(@(t) t{j}, meaning, 'UniformOutput', false);
    if ~isempty(checks)
        s = [s, gbd.trace.guideChecks(checks, lang, {}, 'Units', V, 'Lives', {'L_10', 3})]; %#ok<AGROW>
    end
    after = cellfun(@(k) gbd.ui.str(k, lang), many('next'), 'UniformOutput', false);
    assume = cellfun(@(k) gbd.ui.str(k, lang), many('assume'), 'UniformOutput', false);
    p = text('purpose');
    G{j} = gbd.trace.guide(p(j), m, d, s, reshape(after, 1, []), reshape(assume, 1, []));
end
if isempty(note)
    note = {'', ''};
end
title = text('title');
ref = text('ref');
e = gbd.trace.entry(['agb.' id], title{:}, tex, inT, outT, ref{:}, checks, note{:}, G{:});
end

function s = relation(s, lang)
% A relation in the signs of the language.
if strcmp(lang, 'tr')
    s = regexprep(strrep(s, ', ', '; '), '(?<=\d)\.(?=\d)', ',');
end
end
