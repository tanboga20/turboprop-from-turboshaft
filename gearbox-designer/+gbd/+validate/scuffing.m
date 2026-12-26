function H = scuffing()
%SCUFFING The scuffing check on gears whose scuffing is known, in words.
%   H = gbd.validate.scuffing() has the gears of gbd.therm.provenGears for the page and the report
%   of the validation, each text a pair {tr, en}:
%     title, intro     the heading and what was compared, with the number of gears that agree
%     heads, rows      the table: per gear its speed [m/s], the temperature between the teeth, the
%                      mean scuffing temperature of its oil [°C], what happened to it, whether the
%                      check says the same, the scoring index of the older method [°C], the source
%     classes          'pass' or 'finding' per row
%   The check says the same when the temperature is above the mean for a gear that scuffed and
%   below it for one that ran sound; the index when it is on the same side of 170 °C. The numbers
%   are calculated with the functions of the pages. The texts are in data/strings/design.csv.

say = @(key, varargin) gbd.calc.shared.say(['design_val_scuff_' key], varargin{:});
T = gbd.therm.provenGears();
n = height(T);
right = (T.contact > T.limit) == T.scuffed;
index = (T.index > 170) == T.scuffed;
[rows, classes] = deal(cell(n, 8), cell(1, n));
fate = {'sound', 'scuffed'};
answer = {'wrong', 'right'};
for k = 1:n
    classes{k} = 'finding';
    if right(k)
        classes{k} = 'pass';
    end
    rows(k, :) = {{char(T.name_tr(k)), char(T.name_en(k))}, round(T.v(k)), round(T.contact(k)), round(T.limit(k)), ...
        say(fate{1 + T.scuffed(k)}), say(answer{1 + right(k)}), round(T.index(k)), {char(T.source_tr(k)), char(T.source_en(k))}};
end
heads = cellfun(@(c) say(['col_' c]), {'gear', 'speed', 'contact', 'limit', 'fate', 'answer', 'index', 'source'}, ...
    'UniformOutput', false);
H = struct('title', {say('title')}, 'intro', {say('intro', n, nnz(T.scuffed), nnz(right), nnz(index))}, 'heads', {heads}, ...
    'rows', {rows}, 'classes', {classes});
end
