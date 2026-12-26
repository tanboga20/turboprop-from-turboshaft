function h = controlOf(fig, P, key, lang)
%CONTROLOF The control a callout of a screenshot names.
%   h = controlOf(fig, P, key, lang) is the component of the figure fig, whose open page is
%   P (gbd.tools.Page; [] for a window of its own), that key names in lang:
%     headline         the main result of a calculator
%     in.<id>          the field of an input
%     page.<property>  a component the class of the page names (page.TraceTree,
%                      page.Buttons.compute)
%     anything else    a key of the dictionary: the component that shows this text as its
%                      text, title, placeholder, one of its choices or columns, or its
%                      tooltip, looked for in this order, on the page before the rest of the
%                      window; an entry of the menu for the title of a tool or group
%   Error gbman:callout when no visible component is found.

why = 'the page has no such control';
[headline, fields] = deal(false);
if ~isempty(P)
    [headline, fields] = deal(isprop(P, 'Headline'), isprop(P, 'Fields'));
end
if strcmp(key, 'headline') && headline
    h = P.Headline;
elseif startsWith(key, 'in.') && fields && isfield(P.Fields, key(4:end))
    h = P.Fields.(key(4:end));
elseif startsWith(key, 'page.')
    h = P;
    for name = strsplit(key(6:end), '.')
        if ~(isstruct(h) && isfield(h, name{1})) && ~(isobject(h) && isprop(h, name{1}))
            fail(key, why);
        end
        h = h.(name{1});
    end
elseif isvarname(key)
    h = [];
    words = gbd.ui.str(lang);
    if ~isfield(words, key)
        fail(key, 'the dictionary of the app has no such text');
    end
    text = words.(key);
    roots = {fig};
    if ~isempty(P)
        roots = {P.Root, fig};
    end
    for root = roots
        h = showing(root{1}, text);
        if ~isempty(h)
            break
        end
    end
    why = sprintf('nothing visible shows "%s"', text);
else
    fail(key, why);
end
if ~isscalar(h) || ~isgraphics(h) || ~isShown(h)
    fail(key, why);
end
end

function h = showing(root, text)
% The first visible component under root with this text, by the property that holds it.
C = findall(root);
C = C(arrayfun(@isShown, C));
for prop = {'Text', 'Title', 'Placeholder', 'Items', 'ColumnName', 'Tooltip'}
    for h = reshape(C(arrayfun(@(c) isprop(c, prop{1}), C)), 1, [])
        t = h.(prop{1});
        if ~ischar(t) && ~isstring(t) && ~iscellstr(t)
            continue
        end
        t = regexprep(cellstr(t), '^[▸▾] ', '');    % the arrow of a panel
        if any(strcmp(t, text))
            return
        end
    end
end
h = [];
end

function fail(key, why)
error('gbman:callout', 'The callout %s: %s.', key, why);
end
