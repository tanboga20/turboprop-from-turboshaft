function [items, ids, heads] = libraryItems(what, T, lang, by, need)
%LIBRARYITEMS A library as the lines of a drop-down list, sorted into classes.
%   [items, ids, heads] = gbd.ui.libraryItems('engine', T, lang, by) are the lines of the
%   engines T (gbd.lib.engines) by class: a heading, then its engines from the smallest to the
%   largest, each with its name, power and shaft speed. by is 'power', 'turbine' or 'real'
%   (gbd.lib.classes, gbd.lib.realGearbox). A turboshaft has no propeller gearbox to compare
%   with: it is an example of a conversion, and its class comes last whatever by is. ids
%   holds the id of every line, '#1', '#2' ... for the headings, which cannot be chosen; heads
%   are their places.
%   [...] = gbd.ui.libraryItems('propeller', T, lang, by, need) does the same for the propellers
%   T (gbd.lib.propellers) by 'power', 'blades' or 'material'. With an engine known in need
%   (gbd.lib.propellerFit) the propellers that can take it come first, class by class. Then come
%   those only the maker can answer for, and last those that cannot take it. None is left out:
%   the line of the last two says why.
%   [...] = gbd.ui.libraryItems('example', X, lang, by) does it for the examples X, a table with
%   id, name_tr, name_en and the columns of its engine (gbd.lib.engines).

[items, ids, heads] = deal({}, {}, []);
name = T.(['name_' lang]);
f = @(x, varargin) gbd.ui.fmt(x, lang, varargin{:});
switch by
    case 'real'
        value = arrayfun(@(id) string(gbd.lib.realGearbox(id).class), T.id);
    case 'power'
        value = T.P_TO_kW;
    case 'material'
        value = T.blade_material;
    otherwise
        value = T.(by);
end
[C, k] = gbd.lib.classes(by, value);
[~, order] = sortrows(table(isnan(T.P_TO_kW), T.P_TO_kW, name));
if ~strcmp(what, 'propeller')
    conversion = T.type(order) == "turboshaft";
    classes(order(~conversion));
    if any(conversion)
        R = gbd.lib.classes('real');
        head(R.(lang)(R.class == "conversion"));
        for j = reshape(order(conversion), 1, [])
            add(line(j), T.id(j));
        end
    end
    return
end
F = gbd.lib.propellerFit(T, need);
known = ~isnan(need.P_TO_kW);
classes(order(ismember(F.state(order), ["fits", "open"])));
for state = ["ask", "no"]
    rows = order(F.state(order) == state);
    if ~isempty(rows)
        head(gbd.ui.str(['library_head_' char(state)], lang));
        for j = reshape(rows, 1, [])
            add(sprintf('%s · %s', name(j), gbd.ui.libraryReason(F(j, :), lang, 'short')), T.id(j));
        end
    end
end

    function classes(rows)
        % the rows under the heading of their class
        for c = 1:height(C)
            mine = rows(k(rows) == c);
            if isempty(mine)
                continue
            end
            title = char(C.(lang)(c));
            if strcmp(what, 'propeller') && known
                title = sprintf(gbd.ui.str('library_head_fits', lang), title);
            end
            head(title);
            for m = reshape(mine, 1, [])
                add(line(m), T.id(m));
            end
        end
    end

    function s = line(r)
        % name · diameter · power · speed, what is not given left out
        parts = {char(name(r))};
        if strcmp(what, 'propeller') && ~isnan(T.D_m(r))
            parts{end + 1} = [f(T.D_m(r), 'Decimals', 2) ' m'];
        end
        if ~isnan(T.P_TO_kW(r)) && ~strcmp(what, 'example')
            parts{end + 1} = [f(round(T.P_TO_kW(r))) ' kW'];
        end
        speed = NaN;
        if strcmp(what, 'propeller')
            speed = T.n_max_rpm(r);
        elseif strcmp(what, 'engine')
            speed = T.n_out_rpm(r);
        end
        if ~isnan(speed)
            parts{end + 1} = [f(round(speed)) ' rpm'];
        end
        s = strjoin(parts, ' · ');
    end

    function head(s)
        heads(end + 1) = numel(items) + 1;
        add(s, sprintf('#%d', numel(heads)));
    end

    function add(s, id)
        items{end + 1} = char(s);
        ids{end + 1} = char(id);
    end
end
