function F = writeBom(T, S, folder, base, lang, kinds)
%WRITEBOM A bill of materials as a CSV file and as an Excel workbook.
%   F = gbd.cad.writeBom(T, S, folder, base, lang) writes T and S of gbd.cad.bom, made in
%   lang, to folder/<base>.csv and folder/<base>.xlsx and returns their paths in F.csv and
%   F.xlsx. gbd.cad.writeBom(..., kinds) writes those of kinds only, {'csv'} or {'xlsx'}.
%   An existing file is never replaced: when one of the names is taken, all files get
%   '-01', '-02', ... after base.
%
%   CSV: the parts list alone, a row of headings and one row per part (gbd.io.writeCsv:
%   ';', the decimal mark of lang, UTF-8 with a byte order mark).
%   Workbook (Excel need not be installed), its sheets named in lang:
%     Parça listesi / Parts list    the same list from cell A1, below it the totals, each
%                                   left blank with the reason when a mass in it is not
%                                   known, and the manufacturing rules used with their sources
%     Ürün ağacı / Product tree     gbd.cad.bomTree
%   Numbers are number cells, a mass that is not known an empty cell. gbd.cad.readBom reads
%   both files back.
%   Errors: gbd:cad:bomLang when T and S are in another language than lang, gbd:io:write
%   when folder takes no file.

if nargin < 6
    kinds = {'csv', 'xlsx'};
end
kinds = cellstr(kinds);
if ~strcmp(S.lang, lang)
    error('gbd:cad:bomLang', 'The bill of materials is in the language ''%s'', not in ''%s''.', S.lang, char(lang));
end
lang = char(lang);
name = char(base);
n = 0;
while any(cellfun(@(kind) isfile(fullfile(folder, [name '.' kind])), kinds))
    n = n + 1;
    name = sprintf('%s-%02d', char(base), n);
end
F = struct();
list = cellsOf(T, 'list', lang);
for kind = kinds
    file = fullfile(char(folder), [name '.' kind{1}]);
    if strcmp(kind{1}, 'csv')
        gbd.io.writeCsv(file, list, lang);
    else
        first = stacked({list, totals(S, lang), rules(T, lang)});
        tree = cellsOf(gbd.cad.bomTree(T, S), 'tree', lang);
        gbd.io.writeAtomic(file, @(tmp) writeSheets(tmp, lang, first, tree));
    end
    F.(kind{1}) = file;
end
end

function C = cellsOf(T, which, lang)
% The headings and the rows of a table; a number that is not known and an empty text as [].
[names, heads] = bomColumns(which, lang);
C = cell(height(T) + 1, numel(names));
C(1, :) = heads;
for j = 1:numel(names)
    v = T.(names{j});
    if isnumeric(v)
        c = num2cell(v);
        c(isnan(v)) = {[]};
    else
        c = cellstr(v);
        c(strlength(v) == 0) = {[]};
    end
    C(2:end, j) = c;
end
end

function C = totals(S, lang)
% The totals of S: name, value, unit and why a total is blank or the two masses differ.
t = @(id) gbd.ui.str(['cadbom_' id], lang);
C = {t('totals'), [], [], []
    t('totals_item'), t('totals_value'), t('totals_unit'), t('totals_note')
    t('total_pieces'), S.pieces, [], []};
for total = {'cad', 'readback', 'model', 'difference'}
    value = S.([total{1} '_kg']);
    note = S.([total{1} '_reason_' lang]);
    if isnan(value)
        value = [];
    elseif strcmp(total{1}, 'difference')
        note = S.(['note_' lang]);
    end
    C(end + 1, :) = {t(['total_' total{1}]), value, 'kg', note}; %#ok<AGROW>
end
end

function C = rules(T, lang)
% The manufacturing rules that decided a part of T.
t = @(id) gbd.ui.str(['cadbom_' id], lang);
R = gbd.cad.manufacturingType();
R = R(ismember(R.id, T.mfg_rule), :);
C = [{t('rules'), [], [], [], [], [], []}
    cellfun(@(c) t(['rules_' c]), {'kind', 'condition', 'type', 'basis', 'source', 'url', 'date'}, ...
    'UniformOutput', false)];
for k = 1:height(R)
    when = t('condition_kind');
    if strlength(R.quantity(k)) > 0
        name = t(['quantity_' char(R.quantity(k))]);
        switch R.op(k)
            case "has"
                when = t(['condition_has_' char(R.quantity(k))]);
            case "<="
                when = sprintf(t('condition_max'), name, gbd.ui.fmt(R.limit(k), lang));
            otherwise
                when = sprintf(t('condition_above'), name, gbd.ui.fmt(R.limit(k), lang));
        end
    end
    basis = {'basis_rule', 'basis_assumption'};
    assumed = startsWith(R.source_tr(k), 'uygulamanın varsayımı');
    C(end + 1, :) = {t(['kind_' char(R.kind(k))]), when, t(['type_' char(R.type(k))]), t(basis{1 + assumed}), ...
        char(R.("source_" + lang)(k)), textOf(R.source_url(k)), textOf(R.read_date(k))}; %#ok<AGROW>
end
end

function c = textOf(s)
% A text of the rules as a cell, [] when the rule has none.
c = [];
if strlength(s) > 0
    c = char(s);
end
end

function C = stacked(blocks)
% The blocks one below the other with an empty row between.
wide = max(cellfun(@(b) size(b, 2), blocks));
C = cell(0, wide);
for k = 1:numel(blocks)
    if k > 1
        C(end + 1, :) = cell(1, wide); %#ok<AGROW>
    end
    b = blocks{k};
    C = [C; b, cell(size(b, 1), wide - size(b, 2))]; %#ok<AGROW>
end
end

function writeSheets(file, lang, list, tree)
writecell(list, file, 'Sheet', gbd.ui.str('cadbom_sheet_list', lang), 'UseExcel', false);
writecell(tree, file, 'Sheet', gbd.ui.str('cadbom_sheet_tree', lang), 'UseExcel', false);
end
