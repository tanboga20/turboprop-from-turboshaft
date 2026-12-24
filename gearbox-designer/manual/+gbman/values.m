function [text, x, unit] = values(name, lang, chapter, root)
%VALUES A number of the manual by its name, as the app computes it now.
%   [text, x, unit] = gbman.values(name, lang, chapter, root) is the value name as a
%   reader sees it in lang ('tr' or 'en'), with its unit, the value itself and its unit.
%   chapter is the chapter the name stands in, whose examples it may name; root the
%   folder of the sources (manual when not given). name is one of
%     <example>.headline          the main result of an example (gbman.example;
%                                 'default' for the default inputs)
%     <example>.<symbol>          a row of its results by its symbol in plain form
%                                 (gbd.ui.sym: 'FM,min', 'σred')
%     <example>.row.<id>          a row by its id
%     <example>.check.<id>, <example>.limit.<id>   the value and the limit of a check
%     <example>.in.<id>           an input
%     <run>.mass, <run>.designs   the mass of the selected design of a run (gbman.design)
%                                 and the number of its valid designs
%     <run>.in.<id>               a parameter of the run, entered or derived
%     <run>.<entry>.<name>        an output of an entry of its trace, else an input
%     app.version, app.tools      the version of the app; the number of its tools
%   Error gbman:value for any other name, a symbol two rows share, or a value that is
%   not known.

if nargin < 4
    root = manualFolder();
end
cause = 'unbounded';
if ~contains(name, '.')
    unknown(name);
end
owner = extractBefore(name, '.');
rest = extractAfter(name, '.');
choice = '';
if strcmp(owner, 'app')
    switch rest
        case 'version'
            [text, x, unit] = deal(gbd.version(), gbd.version(), '');
            return
        case 'tools'
            [x, unit] = deal(numel(gbd.tools.catalog()), '');
        otherwise
            unknown(name);
    end
elseif any(strcmp(owner, gbman.design()))
    [x, unit, choice] = ofRun(gbman.design(owner), rest, name, lang);
else
    if nargin < 3 || isempty(chapter)
        unknown(name);
    end
    E = gbman.example(chapter, owner, root);
    cause = gbd.ui.resultCause(E.out);
    [x, unit, choice] = ofExample(E, rest, name, lang);
end
if ~isempty(choice)
    text = choice;
    return
end
if isempty(x) || any(isnan(x(:)))
    error('gbman:value', 'The value %s is not known.', name);
end
if any(strcmp(unit, {'–', '-'}))
    unit = '';
end
text = gbd.ui.valueText(x, lang, 'Unit', unit, 'Cause', cause);
end

function [x, unit, choice] = ofExample(E, rest, name, lang)
% A value of the example: its main result, a row, a check or an input.
choice = '';
kind = regexp(rest, '^(row|check|limit|in)\.(\w+)$', 'tokens', 'once');
if strcmp(rest, 'headline')
    [x, unit] = deal(E.out.headline.value, E.out.headline.unit);
    return
end
if isempty(kind)
    k = find(strcmp(arrayfun(@(r) gbd.ui.sym(r.symbol, 'plain'), E.out.rows, 'UniformOutput', false), rest));
    if numel(k) > 1
        error('gbman:value', '%s: %d rows have this symbol; name the row by its id (%s).', name, numel(k), ...
            strjoin(strcat('row.', {E.out.rows(k).id}), ', '));
    end
    from = E.out.rows;
    field = 'value';
elseif strcmp(kind{1}, 'in')
    k = find(strcmp({E.spec.inputs.id}, kind{2}), 1);
    if isempty(k)
        unknown(name);
    end
    d = E.spec.inputs(k);
    [x, unit] = deal(E.in.(d.id), d.unit);
    if strcmp(d.type, 'choice')
        choice = gbd.ui.str(['choice_' d.id '_' x], lang);
    elseif strcmp(d.type, 'table')
        error('gbman:value', '%s is a table; {{given ...}} shows it.', name);
    end
    return
else
    from = E.out.checks;
    if strcmp(kind{1}, 'row')
        from = E.out.rows;
    end
    k = find(strcmp({from.id}, kind{2}), 1);
    field = strrep(strrep(kind{1}, 'row', 'value'), 'check', 'value');
end
if isempty(k)
    unknown(name);
end
[x, unit] = deal(from(k).(field), from(k).unit);
end

function [x, unit, choice] = ofRun(res, rest, name, lang)
% A value of a design run.
choice = '';
if strcmp(rest, 'mass')
    [x, unit] = deal(gbd.arch.massOf(res.R.best), 'kg');
    return
elseif strcmp(rest, 'designs')
    [x, unit] = deal(sum(res.R.n_designs), '');
    return
elseif startsWith(rest, 'in.')
    defs = gbd.params.definitions();
    d = defs(strcmp({defs.id}, rest(4:end)));
    if isempty(d)
        unknown(name);
    end
    [x, unit] = deal(res.params.(d.id), d.unit);
    if strcmp(d.type, 'choice')
        choice = gbd.ui.choiceName(d.id, char(x), lang);
    end
    return
end
[e, item] = traceEntry(res, rest);
if ~isempty(e)
    for t = {e.outputs, e.inputs}
        k = find(strcmp(t{1}.name, item), 1);
        if ~isempty(k)
            [x, unit] = deal(t{1}.value{k}, t{1}.unit{k});
            if ischar(x)
                choice = x;
            end
            return
        end
    end
end
unknown(name);
end

function unknown(name)
error('gbman:value', 'No value is named %s.', name);
end
