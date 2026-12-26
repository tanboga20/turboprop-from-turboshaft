function R = read(folder)
%READ What ANSYS found in a package folder, beside the results of the app.
%   R = gbd.ansys.read(folder), folder one of gbd.ansys.write, reads veri\uygulama.csv, the results of the app, and those
%   of ANSYS in sonuc\mapdl.csv and sonuc\workbench.csv; for the heat veri\isi_uygulama.csv, sonuc\isil.csv and
%   sonuc\isil_workbench.csv; for the housing with the propeller shaft veri\pervane_uygulama.csv, sonuc\pervane.csv and
%   sonuc\pervane_devir.csv. R is a struct array with an element for each of the five that came to its end:
%     route     'mapdl' (1_MAPDL.bat), 'workbench' (2_WORKBENCH.bat), 'isil' (3_ISIL.bat), 'isil_workbench'
%               (2_WORKBENCH.bat, the heat) or 'pervane' (4_PERVANE.bat)
%     version   '2023 R1', nodes, elements   what was solved
%     cad       whether it was the geometry from CATIA; false for the mesh of the app
%     design    the name of the design
%     loads     the names of the load sets; for the heat, of the three values of the heat transfer of the oil
%     rows      struct array: load, kind, item, name, app, ansys, diff [%], allowed [MPa]. The kinds are 'stress' [MPa] of a zone,
%               'largest' [mm], 'move' [um] and 'tilt' [mrad] of a seat, 'force' [N] and 'moment' [Nm] of the rim,
%               whose name is x, y or z. For the heat they are 'mean', 'most' and 'least' of the housing [°C], 'warm' of
%               a seat [°C], 'move', 'tilt' and 'grow' [um] of a seat and 'hot', the highest thermal stress [MPa].
%               With the propeller shaft they are 'stress', 'bearing' [N], the force of a bearing of this shaft, 'slope'
%               [mrad] of the shaft in it, 'tip' [mm] and 'tip_slope' [mrad] of the shaft at the propeller, and
%               'critical', the two critical speeds [rpm]. app is NaN where the app has no such value, Inf where
%               it finds no critical speed.
%               diff is NaN below 2 % of the largest value of its kind, allowed is NaN for all but the stresses
%   A folder without a package raises gbd:ansys:folder; without results R is 0x0.

R = struct('route', {}, 'version', {}, 'nodes', {}, 'elements', {}, 'cad', {}, 'design', {}, 'loads', {}, 'rows', {});
file = fullfile(folder, 'veri', 'uygulama.csv');
if ~isfile(file)
    error('gbd:ansys:folder', '%s', folder);
end
for route = {'mapdl', 'workbench', 'isil', 'isil_workbench', 'pervane'}
    warm = startsWith(route{1}, 'isil');
    file = fullfile(folder, 'veri', 'uygulama.csv');
    if warm
        file = fullfile(folder, 'veri', 'isi_uygulama.csv');
    elseif strcmp(route{1}, 'pervane')
        file = fullfile(folder, 'veri', 'pervane_uygulama.csv');
    end
    if ~isfile(file)
        continue
    end
    [mine, name] = numbersOf(file);
    file = fullfile(folder, 'sonuc', [route{1} '.csv']);
    if ~isfile(file)
        continue
    end
    his = numbersOf(file);
    if ~isKey(his, 'end 0 0') || ~isKey(his, 'model 0 0')
        continue                                            % ANSYS stopped before its end
    end
    m = his('model 0 0');
    shaft = strcmp(route{1}, 'pervane');
    if shaft
        [mine, his, name] = withShaft(folder, mine, his, name);
    end
    rows = struct('load', {}, 'kind', {}, 'item', {}, 'name', {}, 'app', {}, 'ansys', {}, 'diff', {}, 'allowed', {});
    n = 0;                                                  % the load sets that both have
    while isKey(mine, sprintf('load %d 0', n + 1)) && (~warm || isKey(his, sprintf('heat %d 0', n + 1)))
        n = n + 1;
    end
    for k = 1:n
        add(k, 'mean', 'heat', 0, @(v) v(1));
        add(k, 'most', 'heat', 0, @(v) v(2));
        add(k, 'least', 'heat', 0, @(v) v(3));
        add(k, 'warm', 'warm', items('place'), @(v) v(1));
        add(k, 'hot', 'hot', 0, @(v) v(1));
        add(k, 'stress', 'stress', items('zone'), @(v) v(1));
        add(k, 'bearing', 'bearing', items('bearing'), @(v) norm(v(1:3)));
        add(k, 'slope', 'slope', items('bearing'), @(v) 1000 * v(1));
        add(k, 'tip', 'tip', 0, @(v) v(1));
        add(k, 'tip_slope', 'tip', 0, @(v) 1000 * v(2));
        add(k, 'critical', 'critical', items('critical'), @(v) v(1));
        add(k, 'largest', 'displacement', 0, @(v) v(1));
        add(k, 'move', 'seat', items('place'), @(v) 1000 * norm(v(1:3)));
        add(k, 'tilt', 'seat', items('place'), @(v) 1000 * norm(v(4:5)));
        add(k, 'grow', 'grow', items('place'), @(v) 1000 * v(1));
        for c = 1:3
            add(k, 'force', 'reaction', 0, @(v) v(c), 'xyz', c);
        end
        for c = 1:3
            add(k, 'moment', 'reaction', 0, @(v) v(3 + c) / 1000, 'xyz', c);
        end
    end
    for k = 1:n                                             % a small value would show a large difference
        for kind = unique({rows.kind})
            at = find([rows.load] == k & strcmp({rows.kind}, kind{1}));
            least = 0.02 * max([0, abs([rows(at).app])]);
            for i = at(abs([rows(at).app]) >= least & [rows(at).app] ~= 0 & isfinite([rows(at).ansys]))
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
            elseif strcmp(kind, 'hot')
                row.allowed = v(2);
            elseif i > 0
                from = 'place';
                if shaft
                    from = strrep(kind, 'slope', 'bearing');
                end
                row.name = name(sprintf('%s 0 %d', from, i));
            end
            rows(end + 1) = row;
        end
    end
end

function [mine, his, name] = withShaft(folder, app, ansys, shaftName)
% The rows of the housing with the propeller shaft under the keys of the others. The force of a bearing is that on the housing.
[~, name] = numbersOf(fullfile(folder, 'veri', 'uygulama.csv'));     % the names of the zones and of the design
mine = containers.Map();
his = containers.Map();                                     % not with deal: that would be one map with two names
for key = keys(app)
    part = strsplit(key{1}, ' ');
    k = str2double(part{2});
    i = str2double(part{3});
    switch part{1}
        case 'load'
            mine(key{1}) = app(key{1});
            name(key{1}) = shaftName(key{1});
        case 'bearing'
            mine(key{1}) = [];
            name(key{1}) = shaftName(key{1});
        case 'force'
            mine(sprintf('bearing %d %d', k, i)) = app(key{1});
        case 'slope'
            mine(key{1}) = app(key{1});
        case 'peak'
            mine(sprintf('stress %d %d', k, i)) = app(key{1});
            mine(sprintf('zone 0 %d', i)) = [];
    end
end
at = keys(app);
for key = at(startsWith(at, 'load '))
    k = sscanf(key{1}, 'load %d');
    v = ansys(sprintf('place %d 1', 300 + k));
    mine(sprintf('tip %d 0', k)) = [NaN NaN];
    his(sprintf('tip %d 0', k)) = [norm(v(1:2)), norm(v(4:5))];
    at = keys(ansys);
    for row = at(startsWith(at, sprintf('bearing %d ', 300 + k)))
        i = sscanf(row{1}, 'bearing %*d %d');
        v = ansys(row{1});
        his(sprintf('bearing %d %d', k, i)) = v(1:3);
        his(sprintf('slope %d %d', k, i)) = norm(v(4:5));
    end
    for row = at(startsWith(at, sprintf('stress %d ', k)))
        his(row{1}) = ansys(row{1});
    end
end
file = fullfile(folder, 'sonuc', 'pervane_devir.csv');
if ~isfile(file)                                            % the comparison did not run
    return
end
[turning, way] = numbersOf(file);
n = app('critical 0 0');
for i = 1:2
    key = sprintf('critical 3 %d', i);
    if isKey(turning, key) && ~isempty(turning(key))
        name(sprintf('critical 0 %d', i)) = way(key);
        mine(sprintf('critical 0 %d', i)) = [];
        for row = at(startsWith(at, 'place 3') & endsWith(at, ' 1'))
            k = sscanf(row{1}, 'place 3%d');
            mine(sprintf('critical %d %d', k, i)) = n(min(i, end));
            his(sprintf('critical %d %d', k, i)) = turning(key);
        end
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
