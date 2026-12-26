function [html, missing] = render(chapter, lang, opts)
%RENDER A chapter of the manual as HTML, its placeholders filled from the app.
%   html = gbman.render(chapter, lang)
%   [html, missing] = gbman.render(chapter, lang, Name, Value)
%
%   chapter is the name of a chapter (chapters.csv: 'calc_bolt'), lang 'tr' or 'en'. html
%   is one <section> with the id of the chapter: its title with the number of the chapter,
%   its sections numbered under it (ids <chapter>-1, -2, ...), headings of level 2 to 4 (the
%   parts of the manual are level 1), and every placeholder of manual/README.md filled from the app as it is now. missing lists the screenshots that
%   have no image yet; a framed line stands in their place.
%   Options:
%     'Root'    the folder of the sources (manual of the app)
%     'Shots'   the folder of the images <shot>.png; '' (default) for none
%     'Draw'    false leaves the formulas and drawings as text, for the checks
%     'Runs'    false leaves the numbers and formulas of the design runs other than the
%               study out (gbman.design: they take about half a minute each), for the checks
%   Errors: gbman:placeholder for a placeholder, a dictionary key, a tool, an example or
%   a value that is not there, and gbman:format for a text the format does not hold; both
%   name the file and the line.

arguments
    chapter {mustBeTextScalar}
    lang {mustBeMember(lang, {'tr', 'en'})}
    opts.Root = manualFolder()
    opts.Shots = ''
    opts.Draw (1, 1) logical = true
    opts.Runs (1, 1) logical = true
end
chapter = char(chapter);
C = gbman.chapters(opts.Root);
me = C(strcmp({C.name}, chapter));
if isempty(me)
    error('gbman:chapters', 'chapters.csv does not list the chapter %s.', chapter);
end
file = fullfile(opts.Root, lang, [chapter '.md']);
B = gbman.blocks(file);
ctx = struct('chapter', chapter, 'lang', char(lang), 'root', char(opts.Root), 'shots', char(opts.Shots), ...
    'draw', opts.Draw, 'runs', opts.Runs, 'chapters', C, 'texts', gbman.texts(lang), 'words', gbd.ui.str(lang));
out = cell(1, numel(B));
missing = {};
section = 0;
for k = 1:numel(B)
    b = B(k);
    try
        switch b.type
            case 'heading'
                % Edge writes the text of bold or linked words twice into a bookmark
                text = regexprep(inlineHtml(b.text, ctx), '</?(a|b|strong|em|code)(\s[^>]*)?>', '');
                if b.level == 1
                    out{k} = sprintf('<h2><span class="no">%d</span> %s</h2>\n', me.number, text);
                elseif b.level == 2
                    section = section + 1;
                    out{k} = sprintf('<h3 id="%s-%d"><span class="no">%d.%d</span> %s</h3>\n', chapter, ...
                        section, me.number, section, text);
                else
                    out{k} = sprintf('<h4>%s</h4>\n', text);
                end
            case 'para'
                lead = '';
                if endsWith(b.text, ':')
                    lead = ' class="lead"';                 % on the page of what it introduces
                end
                out{k} = sprintf('<p%s>%s</p>\n', lead, inlineHtml(b.text, ctx));
            case {'note', 'caution'}
                out{k} = sprintf('<div class="box %s"><p><b>%s:</b> %s</p></div>\n', b.type, ...
                    gbd.ui.esc(ctx.texts.(b.type)), inlineHtml(b.text, ctx));
            case 'list'
                out{k} = listHtml(b.items, ctx);
            case 'table'
                cells = cellfun(@(s) inlineHtml(s, ctx), b.rows, 'UniformOutput', false);
                out{k} = tableHtml(cells(1, :), cells(2:end, :), b.right, 'typed');
            case 'formula'
                out{k} = formulaHtml(b.text, ctx);
            otherwise
                [out{k}, noImage] = blockHtml(b.text, ctx);
                missing = [missing, noImage]; %#ok<AGROW>
        end
    catch err
        if ~startsWith(err.identifier, 'gbman:') && ~startsWith(err.identifier, 'gbd:')
            rethrow(err);
        end
        id = 'gbman:placeholder';
        if strcmp(err.identifier, 'gbman:format')
            id = err.identifier;
        end
        error(id, '%s/%s.md:%d: %s', lang, chapter, b.line, err.message);
    end
end
html = sprintf('<section class="chapter" id="%s">\n%s</section>\n', chapter, [out{:}]);
end

function s = listHtml(items, ctx)
% A list, its second level inside the item above; a numbered one starts at the number
% typed at its first item (a list goes on after a screenshot).
s = '';
k = 1;
while k <= numel(items)
    m = k;
    while m < numel(items) && items(m + 1).level == 2
        m = m + 1;
    end
    inner = '';
    if m > k
        sub = items(k + 1:m);
        inner = [newline wrap(sub, cellfun(@(t) ['<li>' inlineHtml(t, ctx) sprintf('</li>\n')], {sub.text}, ...
            'UniformOutput', false))];
    end
    s = [s '<li>' inlineHtml(items(k).text, ctx) inner sprintf('</li>\n')]; %#ok<AGROW>
    k = m + 1;
end
s = wrap(items, {s});
end

function s = wrap(items, li)
if items(1).ordered
    s = sprintf('<ol start="%d">\n%s</ol>\n', items(1).number, [li{:}]);
else
    s = sprintf('<ul>\n%s</ul>\n', [li{:}]);
end
end
