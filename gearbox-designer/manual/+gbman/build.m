function files = build(lang, outDir, opts)
%BUILD The manual of a language as one HTML page and its PDF.
%   files = gbman.build(lang, outDir)
%   files = gbman.build(lang, outDir, Name, Value)
%
%   Writes into outDir (made when missing) the manual in lang, 'tr' or 'en', under the
%   name of texts.csv, file_name, and the version of the app:
%     Kullanim_Kilavuzu-0.4.0.html, .pdf  or  User_Manual-0.4.0.html, .pdf
%     pages_<lang>.csv   'tool;page': the page on which the chapter of each tool begins
%   The manual is a cover, the table of contents and every written chapter in the order
%   of chapters.csv, each part on a page of its own; the version stands on the cover and
%   at the foot of every page. The page is printed twice: Edge numbers the pages, the first
%   print tells where each chapter stands (gbman.contents), the second has the numbers
%   in its table of contents. Should they still differ, it is printed again, at most
%   PRINTS times.
%   files is a struct with the fields html, pdf and pages ('' for what was not written)
%   and missing, the screenshots without an image.
%   Options: 'Root' and 'Shots' as in gbman.render; 'Pdf' false writes the HTML alone.
%   Errors: those of gbman.render; gbman:print when Edge prints no PDF; gbman:contents
%   when the numbers do not settle.

arguments
    lang {mustBeMember(lang, {'tr', 'en'})}
    outDir {mustBeTextScalar}
    opts.Root = manualFolder()
    opts.Shots = ''
    opts.Pdf (1, 1) logical = true
end
PRINTS = 4;
lang = char(lang);
outDir = char(outDir);
if ~isfolder(outDir)
    mkdir(outDir);
end
T = gbman.texts(lang);
C = gbman.chapters(opts.Root);
C = C([C.written]);
if isempty(C)
    error('gbman:chapters', 'No chapter of %s is written.', opts.Root);
end
body = cell(1, numel(C));
missing = {};
for k = 1:numel(C)
    [body{k}, m] = gbman.render(C(k).name, lang, 'Root', opts.Root, 'Shots', opts.Shots);
    missing = [missing, m]; %#ok<AGROW>
end
name = fullfile(outDir, sprintf('%s-%s', T.file_name, gbd.version()));
files = struct('html', [name '.html'], 'pdf', '', 'pages', '', 'missing', {missing});
pages = NaN(1, numel(C));
for n = 1:PRINTS
    gbd.io.writeAtomic(files.html, page(C, body, pages, T, lang));
    if ~opts.Pdf
        return
    end
    [ok, why] = printManual(files.html, [name '.pdf']);
    if ~ok
        error('gbman:print', 'Microsoft Edge did not print %s: %s.', files.html, why);
    end
    P = gbman.contents([name '.pdf']);
    [~, at] = ismember({C.name}, {P.anchors.name});
    now = [P.anchors(at).page];
    if isequal(now, pages)
        break
    end
    if n == PRINTS
        error('gbman:contents', 'The pages of the chapters still move after %d prints.', PRINTS);
    end
    pages = now;
end
files.pdf = [name '.pdf'];
files.pages = fullfile(outDir, ['pages_' lang '.csv']);
isTool = ~cellfun(@isempty, {C.tool});
rows = arrayfun(@(k) sprintf('%s;%d\n', C(k).tool, pages(k)), find(isTool), 'UniformOutput', false);
gbd.io.writeAtomic(files.pages, [sprintf('tool;page\n') rows{:}]);
end

function html = page(C, body, pages, T, lang)
% The whole page: style, cover, table of contents, the chapters by part.
esc = @gbd.ui.esc;
W = gbd.ui.str(lang);
version = sprintf('%s %s', T.version, gbd.version());
css = fileread(fullfile(manualFolder(), 'style.css'), 'Encoding', 'UTF-8');
css = [css footer(version) sprintf('@page front { @bottom-left { content: none } @bottom-right { content: none } }\n')];
parts = '';
for k = 1:numel(C)
    title = regexp(body{k}, '<h2>(.*?)</h2>', 'tokens', 'once');
    running = regexprep(regexprep(title{1}, '<sub>|</sub>|<[^>]*>', ''), '\s+', ' ');
    css = [css sprintf('@page c%d { @top-left { content: %s } }\n#%s { page: c%d }\n', k, cssText(running), C(k).name, k)]; %#ok<AGROW>
    if k == 1 || C(k).part ~= C(k - 1).part
        parts = [parts sprintf(['<section class="part"><p>%s %d</p><h1>%s</h1></section>\n'], ...
            esc(T.part), C(k).part, esc(T.(sprintf('part_%d', C(k).part))))]; %#ok<AGROW>
    end
    parts = [parts body{k}]; %#ok<AGROW>
end
html = [sprintf(['<!DOCTYPE html>\n<html lang="%s">\n<head>\n<meta charset="utf-8">\n<title>%s</title>\n' ...
    '<meta name="author" content="Hamit Tanboğa">\n<style>\n'], lang, esc([W.ui_title ' - ' T.title])) css sprintf('</style>\n</head>\n<body>\n') ...
    sprintf(['<section class="cover">\n<p class="app">%s</p>\n<p class="title">%s</p>\n' ...
    '<p class="version">%s</p>\n<p class="author">Hamit Tanboğa</p>\n</section>\n'], esc(W.ui_title), ...
    esc(T.title), esc(version)) contentsHtml(C, body, pages, T, lang) parts sprintf('</body>\n</html>\n')];
end

function html = contentsHtml(C, body, pages, T, lang)
% The table of contents: the parts, the groups of the tools, the chapters, and the
% sections of a chapter that is no tool (those of a tool are always the same seven).
W = gbd.ui.str(lang);
html = '';
group = '';
for k = 1:numel(C)
    if k == 1 || C(k).part ~= C(k - 1).part
        html = [html sprintf('<p class="part">%s</p>\n', gbd.ui.esc(T.(sprintf('part_%d', C(k).part))))]; %#ok<AGROW>
    end
    if ~isempty(C(k).tool) && ~strcmp(group, extractBefore(C(k).tool, '.'))
        group = extractBefore(C(k).tool, '.');
        html = [html sprintf('<p class="group">%s</p>\n', gbd.ui.esc(W.(['group_' group])))]; %#ok<AGROW>
    end
    title = regexp(body{k}, '<h2>(.*?)</h2>', 'tokens', 'once');
    number = '000';
    if ~isnan(pages(k))
        number = sprintf('%d', pages(k));
    end
    html = [html sprintf(['<p class="line"><a href="#%s"><span class="what">%s</span><span class="dots"></span>' ...
        '<span class="at">%s</span></a></p>\n'], C(k).name, unlinked(title{1}), number)]; %#ok<AGROW>
    if isempty(C(k).tool)
        s = regexp(body{k}, '<h3[^>]*>(.*?)</h3>', 'tokens');
        s = cellfun(@(t) ['<span>' unlinked(t{1}) '</span>'], s, 'UniformOutput', false);
        if ~isempty(s)
            html = [html sprintf('<p class="sections">%s</p>\n', strjoin(s, ' · '))]; %#ok<AGROW>
        end
    end
end
html = sprintf('<section class="contents">\n<h1>%s</h1>\n%s</section>\n', gbd.ui.esc(T.contents), html);
end

function s = unlinked(html)
% The text of a heading without the links and the bold of its placeholders.
s = regexprep(html, '</?(a|b)(\s[^>]*)?>', '');
end

function s = footer(version)
s = sprintf('@page { @bottom-left { content: %s } }\n', cssText(version));
end

function s = cssText(text)
% A text of HTML as a string of a style sheet.
for e = {'&lt;', '<'; '&gt;', '>'; '&quot;', '"'; '&#39;', ''''; '&amp;', '&'}'
    text = strrep(text, e{1}, e{2});
end
s = ['"' strrep(strrep(text, '\', '\\'), '"', '\"') '"'];
end
