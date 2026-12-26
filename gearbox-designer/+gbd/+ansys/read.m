function R = read(folder)
%READ What ANSYS found in a package folder, beside the results of the app.
%   R = gbd.ansys.read(folder), folder one of gbd.ansys.write, reads veri\uygulama.csv, the results of the app, and those
%   of ANSYS in sonuc\mapdl.csv and sonuc\workbench.csv. R is a struct array with an element for each of the two that came
%   to its end:
%     route     'mapdl' (1_MAPDL.bat) or 'workbench' (2_WORKBENCH.bat)
%     version   '2023 R1', nodes, elements   what was solved
%     cad       whether it was the geometry from CATIA; false for the mesh of the app
%     design    the name of the design
%     loads     the names of the load sets
%     rows      struct array: load, kind, item, name, app, ansys, diff [%], allowed [MPa]. The kinds are 'stress' [MPa] of a zone,
%               'largest' [mm], 'move' [um] and 'tilt' [mrad] of a seat, 'force' [N] and 'moment' [Nm] of the rim,
%               whose name is x, y or z. diff is NaN below 2 % of the largest value of its kind, allowed is NaN
%               for all but the stress
%   A folder without a package raises gbd:ansys:folder; without results R is 0x0.

R = struct('route', {}, 'version', {}, 'nodes', {}, 'elements', {}, 'cad', {}, 'design', {}, 'loads', {}, 'rows', {});
file = fullfile(folder, 'veri', 'uygulama.csv');
if ~isfile(file)
    error('gbd:ansys:folder', '%s', folder);
end
[mine, name] = numbersOf(file);
n = 0;
while isKey(mine, sprintf('load %d 0', n + 1))
    n = n + 1;
end
for route = {'mapdl', 'workbench'}
    file = fullfile(folder, 'sonuc', [route{1} '.csv']);
    if ~isfile(file)
        continue
    end
    his = numbersOf(file);
    if ~isKey(his, 'end 0 0') || ~isKey(his, 'model 0 0')
        continue                                            % ANSYS stopped before its end
    end
    m = his('model 0 0');
    rows = struct('load', {}, 'kind', {}, 'item', {}, 'name', {}, 'app', {}, 'ansys', {}, 'diff', {}, 'allowed', {});
    for k = 1:n
        add(k, 'stress', 'stress', items('zone'), @(v) v(1));
        add(k, 'largest', 'displacement', 0, @(v) v(1));
        add(k, 'move', 'seat', items('place'), @(v) 1000 * norm(v(1:3)));
        add(k, 'tilt', 'seat', items('place'), @(v) 1000 * norm(v(4:5)));
        for c = 1:3
            add(k, 'force', 'reaction', 0, @(v) v(c), 'xyz', c);
        end
        for c = 1:3
            add(k, 'moment', 'reaction', 0, @(v) v(3 + c) / 1000, 'xyz', c);
        end
    end
    for k = 1:n                                             % a small value would show a large difference
        for kind = {'largest', 'move', 'tilt', 'stress', 'force', 'moment'}
            at = find([rows.load] == k & strcmp({rows.kind}, kind{1}));
            least = 0.02 * max([0, abs([rows(at).app])]);
            for i = at(abs([rows(at).app]) >= least & [rows(at).app] ~= 0)
                rows(i).diff = 100 * (rows(i).ansys / rows(i).app - 1);
            end
        end
    end
    version = round(10 * m(1));
    R(end + 1) = struct('route', route{1}, 'version', sprintf('20%d R%d', floor(version / 10), mod(version, 10)), ...
        'nodes', m(2), 'elements', m(3), 'cad', numel(m) > 3 && m(4) == 1, 'design', name('design 0 0'), ...
        'loads', {arrayfun(@(k) name(sprintf('load %d 0', k)), 1:n, 'UniformOutput', false)}, 'rows', rows); %#ok<AGROW>
end

    function list = items(kind)
        list = regexp(keys(mine), ['^' kind ' 0 (\d+)$'], 'tokens', 'once');
        list = sort(cellfun(@(t) str2double(t{1}), list(~cellfun(@isempty, list))));
    end

    function add(k, kind, what, list, value, axes, c)
        for i = list
            key = sprintf('%s %d %d', what, k, i);
            if ~isKey(mine, key) || ~isKey(his, key)
                continue
            end
            v = mine(key);
            row = struct('load', k, 'kind', kind, 'item', i, 'name', '', 'app', value(v), 'ansys', value(his(key)), ...
                'diff', NaN, 'allowed', NaN);
            if nargin > 5
                [row.item, row.name] = deal(c, axes(c));
            elseif strcmp(kind, 'stress')
                [row.name, row.allowed] = deal(name(sprintf('zone 0 %d', i)), v(2));
            elseif strcmp(what, 'seat')
                row.name = name(sprintf('place 0 %d', i));
            end
            rows(end + 1) = row;
        end
    end
end

function [values, names] = numbersOf(file)
% The rows of a results file: their numbers and their name by 'kind load item'.
values = containers.Map();
names = containers.Map();
lines = splitlines(fileread(file, 'Encoding', 'UTF-8'));
for line = reshape(lines(2:end), 1, [])
    text = line{1};
    quote = find(text == '"');
    name = '';
    if numel(quote) > 1
        name = text(quote(1) + 1:quote(end) - 1);
        text = text(1:quote(1) - 1);
    end
    cells = strtrim(strsplit(text, ','));
    if numel(cells) < 3 || any(isnan(str2double(cells(2:3))))
        continue
    end
    key = sprintf('%s %d %d', cells{1}, str2double(cells(2:3)));
    v = str2double(cells(4:end));
    values(key) = v(~isnan(v));
    names(key) = name;
end
end
