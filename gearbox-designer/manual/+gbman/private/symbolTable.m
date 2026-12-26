function html = symbolTable(ctx)
%SYMBOLTABLE The index of the symbols: each symbol, what it means and in which tools.
%   html = symbolTable(ctx) gathers the symbols of the parameters of a design
%   (gbd.params.definitions) and of the inputs and the results of every calculator (its
%   spec and its result with the default inputs), a row per symbol, sorted by the plain
%   form of the symbol, Greek letters last; under a symbol a line per meaning with its
%   unit and the tools that use it so. A result whose name the calculator makes for the
%   case at hand (a jet by its number, a mesh by its teeth), and which is therefore no text
%   of the dictionary, is left out.

lang = ctx.lang;
found = cell(0, 5);                                     % plain, html, meaning, unit, tool
defs = gbd.params.definitions();
T = gbd.tools.catalog();
fixed = struct2cell(ctx.words);
engine = T(strcmp({T.id}, 'design.engine')).(['title_' lang]);
for d = defs
    sym = gbd.ui.symbolHtml(d.id);
    if ~isempty(sym)
        label = gbd.ui.symbolHtml(d.id, lang);
        found(end + 1, :) = {gbd.ui.sym(d.id, 'plain'), sym, label(1:end - numel(sym) - 3), d.unit, engine}; %#ok<AGROW>
    end
end
for e = T(~cellfun(@isempty, {T.calc}))
    E = gbman.example(strrep(e.id, '.', '_'), 'default', ctx.root);
    named = E.out.rows(ismember({E.out.rows.(['label_' lang])}, fixed));
    for r = [arrayfun(@(d) {d.symbol; d.(['label_' lang]); d.unit}, reshape(E.spec.inputs, 1, []), 'UniformOutput', false), ...
            arrayfun(@(d) {d.symbol; d.(['label_' lang]); d.unit}, reshape(named, 1, []), 'UniformOutput', false)]
        [symbol, label, unit] = r{1}{:};
        if isempty(strtrim(symbol)) || contains(symbol, ', ')       % none, or several in one
            continue
        end
        if isempty(gbd.ui.sym(symbol, 'plain'))
            continue
        end
        found(end + 1, :) = {gbd.ui.sym(symbol, 'plain'), gbd.ui.symbolHtml(symbol), gbd.ui.esc(label), ...
            unit, e.(['title_' lang])}; %#ok<AGROW>
    end
end
greek = cellfun(@(s) s(1) > 879 && s(1) < 1024, found(:, 1));
keys = strcat(num2cell(char('0' + greek)), lower(found(:, 1)), {char(1)}, found(:, 1));
[~, order] = sort(keys);
found = found(order, :);
rows = cell(0, 3);
k = 1;
while k <= size(found, 1)
    same = find(strcmp(found(:, 1), found{k, 1}));
    [meanings, first] = unique(strcat(found(same, 3), {char(1)}, found(same, 4)), 'stable');
    lines = cell(numel(meanings), 2);
    for m = 1:numel(meanings)
        r = found(same(first(m)), :);
        own = same(strcmp(strcat(found(same, 3), {char(1)}, found(same, 4)), meanings{m}));
        unit = '';
        if ~any(strcmp(r{4}, {'', '–', '-'}))
            unit = [' [' gbd.ui.esc(r{4}) ']'];
        end
        lines(m, :) = {[r{3} unit], gbd.ui.esc(strjoin(unique(found(own, 5), 'stable'), '; '))};
    end
    for m = 1:size(lines, 1)
        sym = '';
        if m == 1
            sym = found{k, 2};
        end
        rows(end + 1, :) = {sym, lines{m, :}}; %#ok<AGROW>
    end
    k = same(end) + 1;
end
heads = cellfun(@gbd.ui.esc, {ctx.words.export_col_symbol, ctx.texts.col_meaning, ctx.texts.col_tools}, 'UniformOutput', false);
html = tableHtml(heads, rows, false(1, 3), 'symbols');
end
