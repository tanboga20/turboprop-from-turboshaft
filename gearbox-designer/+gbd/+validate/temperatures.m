function H = temperatures()
%TEMPERATURES The comparison of the temperature calculation with a measurement, in words.
%   H = gbd.validate.temperatures() has the texts of gbd.therm.benchmark for the page and the
%   report of the validation, each a pair {tr, en}:
%     title                 the heading
%     intro                 cell of paragraphs: what was compared, which parts lie outside the
%                           limit and by how much, and why that may be
%     heads, rows           the table: per part its largest difference. rows is a cell with a row
%                           per part: part, torque [%], measured, middle, range [°C], difference,
%                           limit [K], state; a number or a pair
%     classes               'pass' or 'finding' per row
%     effect_title, effect_intro, effect_heads, effects
%                           in which direction the difference pushes each result (stricter or
%                           milder) and what the app does about it
%   The numbers follow from the coefficients in use. The texts are in data/strings/design.csv.

say = @(key, varargin) gbd.calc.shared.say(['design_val_heat_' key], varargin{:});
[~, W] = gbd.therm.benchmark();
n = height(W);
[rows, classes, outside] = deal(cell(n, 8), cell(1, n), {});
for k = 1:n
    w = W(k, :);
    name = say(char(w.part));
    range = cellfun(@(lang) sprintf('%s – %s', gbd.ui.fmt(round(w.lo), lang), gbd.ui.fmt(round(w.hi), lang)), ...
        {'tr', 'en'}, 'UniformOutput', false);
    classes{k} = 'finding';
    if w.inside
        classes{k} = 'pass';
    end
    state = {gbd.ui.str(['design_val_heat_' classes{k}], 'tr'), gbd.ui.str(['design_val_heat_' classes{k}], 'en')};
    rows(k, :) = {name, 100 * w.f_T, round(w.measured), round(w.mid), range, round(w.difference), w.limit, state};
    if ~w.inside
        which = 'hot';
        if w.difference < 0
            which = 'cold';
        end
        outside{end + 1} = say(which, name, 100 * w.f_T, round(abs(w.difference)), w.limit); %#ok<AGROW>
    end
end
H = struct('title', {say('title')}, 'note', {say('note')}, 'intro', {{say('intro')}}, 'heads', {heads({'part', 'torque', 'measured', 'mid', 'range', ...
    'difference', 'limit', 'state'})}, 'rows', {rows}, 'classes', {classes}, 'effect_title', {say('effect_title')}, ...
    'effect_intro', {say('effect_intro')}, 'effect_heads', {heads({'result', 'effect', 'action'})}, 'effects', {{}});
if isempty(outside)
    H.intro{end + 1} = say('all_inside', W.limit(1));
else
    H.intro = [H.intro, outside, {say('why')}];
end
b = gbd.therm.bias();
milder = {'ring_backlash', 'planet_play', 'play', 'inner_fit'};
for id = [milder, {'sun_backlash', 'outer_fit', 'scuffing', 'steel'}]
    word = 'stricter';
    if any(strcmp(id{1}, milder))
        word = 'milder';
    end
    text = say(['do_' id{1}]);
    if any(strcmp(id{1}, {'ring_backlash', 'planet_play'}))
        text = say(['do_' id{1}], b.gear);
    end
    H.effects(end + 1, :) = {say(['on_' id{1}]), say(word), text};
end
end

function h = heads(names)
h = cellfun(@(k) gbd.calc.shared.say(['design_val_heat_col_' k]), names, 'UniformOutput', false);
end
