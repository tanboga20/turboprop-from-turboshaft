function html = inlineHtml(text, ctx)
%INLINEHTML A line of a chapter as HTML: its placeholders filled, its marks set.
%   html = inlineHtml(text, ctx) for the text of a paragraph, a list item, a cell or a
%   heading: `code`, {{ui ...}}, {{param ...}}, {{tool ...}}, {{ref ...}}, {{value ...}}, $symbols$,
%   [text](https://...), **bold** and *italic*; everything else is escaped. ctx is the
%   context of gbman.render.

[plain, marks] = regexp(text, '`[^`]+`|\{\{[^{}]*\}\}|\$[^$]+\$|\[[^\]]+\]\(https?://[^)\s]+\)', ...
    'split', 'match');
done = cell(1, numel(marks));
for k = 1:numel(marks)
    m = marks{k};
    switch m(1)
        case '`'
            done{k} = ['<code>' gbd.ui.esc(m(2:end - 1)) '</code>'];
        case '{'
            done{k} = placeholder(strtrim(m(3:end - 2)), ctx);
        case '$'
            done{k} = symbolText(m(2:end - 1), ctx.lang);
        otherwise
            t = regexp(m, '^\[(.+)\]\((.+)\)$', 'tokens', 'once');
            done{k} = sprintf('<a href="%s">%s</a>', gbd.ui.esc(t{2}), gbd.ui.esc(t{1}));
    end
end
HOLD = 57344;                                       % a private character per mark
s = plain{1};
for k = 1:numel(marks)
    s = [s char(HOLD + k) plain{k + 1}]; %#ok<AGROW>
end
s = gbd.ui.esc(s);
s = regexprep(s, '\*\*(\S(?:.*?\S)??)\*\*', '<strong>$1</strong>');
s = regexprep(s, '(?<![\w*])\*([^\s*](?:[^*]*[^\s*])?)\*(?![\w*])', '<em>$1</em>');
for k = 1:numel(marks)
    s = strrep(s, char(HOLD + k), done{k});
end
html = regexprep(s, '([?!])((?:</(?:b|strong|em)>)+)\.(?!\.)', '$1$2');     % no full stop after a name that asks
end

function html = placeholder(text, ctx)
% A placeholder that stands inside a line.
[name, rest] = strtok(text);
rest = strtrim(rest);
switch name
    case 'ui'
        html = ['<b class="ui">' regexprep(uiHtml(rest, ctx), '\s*:$', '') '</b>'];   % a name in a sentence
    case 'param'
        defs = gbd.params.definitions();
        d = defs(strcmp({defs.id}, rest));
        if isempty(d)
            error('gbman:placeholder', 'the design has no parameter %s', rest);
        end
        html = ['<b class="ui">' gbd.ui.prose(d.(['label_' ctx.lang]), 'html') '</b>'];
    case 'tool'
        T = gbd.tools.catalog('All');
        e = T(strcmp({T.id}, rest));
        if isempty(e)
            error('gbman:placeholder', 'the app has no tool %s', rest);
        end
        html = ['<b class="ui">' gbd.ui.esc(e.(['title_' ctx.lang])) '</b>'];
        c = ctx.chapters(strcmp({ctx.chapters.tool}, rest));
        if ~isempty(c) && c.written && ~strcmp(c.name, ctx.chapter)
            html = sprintf('<a class="to" href="#%s">%s</a>', c.name, html);
        end
    case 'ref'
        c = ctx.chapters(strcmp({ctx.chapters.name}, rest));
        if isempty(c)
            error('gbman:placeholder', 'chapters.csv lists no chapter %s', rest);
        end
        if ~c.written
            html = ['<i>' gbd.ui.esc(rest) '</i>'];     % shown until its text is there
            return
        end
        html = sprintf('<a class="to" href="#%s"><i>%s</i> (%s %d)</a>', c.name, ...
            chapterTitle(c.name, ctx), gbd.ui.esc(ctx.texts.chapter), c.number);
    case 'value'
        if ~ctx.runs && any(strcmp(extractBefore([rest '.'], '.'), setdiff(gbman.design(), {'study', 'fixed'})))
            html = '…';
            return
        end
        text = gbman.values(rest, ctx.lang, ctx.chapter, ctx.root);
        html = ['<span class="val">' gbd.ui.esc(strrep(text, ' ', char(160))) '</span>'];
    otherwise
        if any(strcmp(name, blockNames()))
            error('gbman:placeholder', '{{%s}} stands alone on its line', name);
        end
        error('gbman:placeholder', 'no placeholder is named {{%s}}', name);
end
end
