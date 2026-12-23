function html = sourceTable(ctx)
%SOURCETABLE The index of the sources of the app's data, a row per data file.
%   html = sourceTable(ctx) reads every CSV file under data (the dictionary and the FEA
%   set aside) with a column source_url, source or source_<lang>: the addresses it names,
%   those of a site with more than FEW pages as the site and the number of its pages; else
%   what its source texts name (documentsOf); and the days it was read. What a file
%   holds is the row data_<file> of manual/texts.csv; a file without one is an error, so
%   a new data file is named before the manual is made.

FEW = 3;
data = fullfile(manualFolder(), '..', 'data');
files = [dir(fullfile(data, '*.csv')); dir(fullfile(data, '*', '*.csv'))];
rows = cell(0, 3);
for f = reshape(files, 1, [])
    [~, sub] = fileparts(f.folder);
    [~, name] = fileparts(f.name);
    if strcmp(sub, 'strings') || strcmp(name, 'strings') || strcmp(sub, 'fea_t700')
        continue
    end
    T = gbd.lib.readLibrary(fullfile(f.folder, f.name), {});
    names = T.Properties.VariableNames;
    if ~any(ismember({'source_url', 'source', ['source_' ctx.lang]}, names))
        continue
    end
    if ~isfield(ctx.texts, ['data_' name])
        error('gbman:placeholder', 'manual/texts.csv does not say what data/.../%s holds (data_%s)', f.name, name);
    end
    read = '';
    if any(strcmp(names, 'source_url'))
        text = strjoin(addresses(T.source_url, FEW, ctx), '<br>');
        read = strjoin(unique(cellstr(rmmissing(T.read_date))), ', ');
    else
        own = names(ismember(names, {'source', ['source_' ctx.lang]}));
        text = gbd.ui.esc(documentsOf(cellstr(rmmissing(T.(own{end}))), ctx));
    end
    rows(end + 1, :) = {gbd.ui.esc(ctx.texts.(['data_' name])), text, gbd.ui.esc(read)}; %#ok<AGROW>
end
heads = cellfun(@gbd.ui.esc, {ctx.texts.col_data, ctx.words.page_col_source, ctx.texts.col_read}, 'UniformOutput', false);
html = tableHtml(heads, rows, false(1, 3), 'sources');
end

function text = documentsOf(texts, ctx)
% What source texts name, each once: the documents by their numbers; the row of the sources
% of the materials for a file that refers to them by their ids; else the texts themselves,
% as far as their first colon.
DOCUMENTS = ['SAE \d+|EASA TCDS IM\.[EP]\.\d+|NASA[ /](?:CR|TP|TM)-\d+(?:-\d+)?|ASME \d+-GT-\d+|' ...
    'US [\d,]+\d|ISO(?:/T[RS])? \d+(?:-\d+)?(?::\d+)?|14 CFR \d+\.\d+|CS-E \d+|AGMA [\dA-Z]+-[A-Z]?\d+|' ...
    'turboprop-from-turboshaft|NDARC'];
texts = reshape(texts(~cellfun(@isempty, texts)), 1, []);
if ~isempty(texts) && all(startsWith(texts, 'src_'))
    text = sprintf(ctx.texts.sources_in, ctx.texts.data_sources);
    return
end
found = regexp(strjoin(texts, ' '), DOCUMENTS, 'match');
if isempty(found)
    found = regexprep(texts, ':.*$', '');
end
text = strjoin(unique(found, 'stable'), '; ');
end

function lines = addresses(urls, few, ctx)
% The addresses of a file, each once; a site with more than few pages in one line.
urls = strtrim(strsplit(char(strjoin(rmmissing(urls), ' | ')), ' | '));
urls = unique(urls, 'stable');
site = regexprep(urls, '^https?://([^/]+).*$', '$1');
lines = {};
for s = unique(site, 'stable')
    own = urls(strcmp(site, s{1}));
    if numel(own) > few
        lines{end + 1} = gbd.ui.esc(sprintf(ctx.texts.pages_of, s{1}, numel(own))); %#ok<AGROW>
    else
        for u = own
            lines{end + 1} = sprintf('<a href="%s">%s</a>', gbd.ui.esc(u{1}), gbd.ui.esc(u{1})); %#ok<AGROW>
        end
    end
end
end
