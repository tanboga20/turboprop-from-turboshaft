function [T, W] = proposals(part, R, overrides)
%PROPOSALS The tolerances, datums and surface finishes a part gets from the drawing rules.
%   [T, W] = gbd.cad.drw.proposals(part)
%   [T, W] = gbd.cad.drw.proposals(part, R, overrides)
%     part       a part of the part plan (gbd.cad.newPart), its surfaces with the fields
%                bearing, load and on that gbd.cad.drw.seatBearings adds. bearing is what sits on
%                a bearing seat ('roller', 'ball' or 'qj', a four-point contact ball bearing)
%                or runs on a raceway ('roller' or 'plain'); without it such a surface gets no
%                fit and no rule of a rolling bearing, but the warning bearing_unknown. load is
%                'light', 'normal' or 'heavy' (P/C as gbd.calc.fits.seat has it), '' for
%                normal. on is 'spline' for a bore that sits on a splined shaft: it takes the
%                rules of a spline_seat. psi, the relative clearance of a plain bearing, when
%                left out that of gbd.arch.stage.plainPlanet
%     R          the rules, gbd.cad.drw.rules() when left out
%     overrides  what the user changed: struct array with key (that of a proposal) and any of
%                  class     fits and classes: another class
%                  value_mm  frames: another tolerance, above 0 up to 10 mm
%                  datums    frames: 'A', 'A|B', 'A-B' or a cellstr of them; 'none' for no datum
%                  modifier  frames: 'none', 'mmc' or 'lmc'
%                  Ra        finishes: another roughness, above 0 up to 50 µm
%                  remove    true takes the proposal off the drawing
%                A field that is missing, empty or NaN changes nothing. Keys of other parts
%                are passed over.
%
%   T has the struct arrays
%     fits      key, surfaceId, d [mm], class
%     datums    letter, surfaceIds (cellstr), kind ('axis' or 'plane'), of ('PD' for the axis
%               of the pitch circle of a spline, to be written beside the letter; else '').
%               Only the datums a frame refers to
%     frames    key, surfaceId, characteristic, zone ('dia' or 'width'), value_mm, modifier
%               ('none', 'mmc' or 'lmc'), pattern ('CZ' where the zones of several equal
%               surfaces are one pattern, else ''), datumRefs (cellstr; 'A-B' is the common axis of
%               two datums)
%     classes   key, surfaceId, kind ('gear_class' of ISO 1328-1 or 'spline_class' of
%               ISO 4156-1), class
%     surfaces  key, surfaceId, Ra [µm]
%     removed   key, list (the name of one of the above) and item: what the user took off
%     noRule    surfaceId, type, reason_tr, reason_en: the surfaces without a rule for a fit,
%               a frame, a class or a finish (a datum letter alone is no tolerance) and why:
%               the row "none" of the rules for this surface, or that the file has no row
%   and each proposal has ruleId, source_tr, source_en and origin, 'kural' for the rule as
%   it is and 'kullanıcı' for a changed one; all but the finishes also explain_tr, explain_en.
%   Keys: <part id>/<surface id>/ and 'fit', 'Ra', the kind of a class or the characteristic.
%
%   No value comes from anywhere but a rule or the user. A proposal that cannot be
%   evaluated or that breaks a frame rule is left out, with a warning in W (gbd.calc.warn)
%   whose field is its key; a change that is not allowed gives an error there, and the
%   rule's own proposal stays. Codes: those of gbd.cad.drw.validateFrame, and
%     bearing_unknown          the rule depends on the bearing, which is not known
%     fit_range, fit_class     no rule for the diameter; no class for this surface
%     frame_value, Ra_value    a value that is not known or not allowed
%     class_value              no class of a gear or a spline
%     override_unknown         a change of a proposal this part does not have
%     fit_basis                an 'info', once per part with fits from the makers' tables:
%                              these are for solid steel shafts and iron or steel housings;
%                              this shaft is hollow, or the seats of this aluminium housing
%                              need steel liners
%     fit_large                an 'info': the class of a fit above 500 mm, whose deviations
%                              gbd.std.iso286.limits does not give
%     housing_halves           an 'info', once per half of a housing with seats: their place
%                              to the seats of the other half is not on this sheet
%
%   The rules are read as gbd.cad.drw.rules describes them. Of several that meet a surface,
%   one of the part's own kind counts before one for every part, then the first of the
%   file; a gear cut on its shaft also takes the rules of a shaft. The inner ring of a
%   bearing turns with its shaft, the outer one stands in the housing; a 'qj' takes the rules
%   of a ball bearing where it has none of its own. The finish of a bearing seat follows from
%   the grade of its fit, the run-out of teeth from their class. The class film_<hole> is that
%   of a journal in a plain bearing (gbd.cad.drw.filmClass). A seat of a 'qj' is taken as a
%   datum only where there is no other: this bearing has radial clearance in its housing.
%   Of the frames of one characteristic a surface takes the first whose datums the part has
%   and that does not refer to the surface itself.
%   The names of the datums in the rules are relative: the letters are given in the part
%   (gbd.cad.drw.datumLetters), and a name without a surface keeps a letter no datum has.

if nargin < 2 || isempty(R)
    R = gbd.cad.drw.rules();
end
if nargin < 3
    overrides = [];
end
changes = changesOf(part, overrides);
W = gbd.calc.warn();
S = reshape(part.surfaces, 1, []);
source = {'ruleId', 'source_tr', 'source_en', 'origin'};
why = {'explain_tr', 'explain_en'};
T = struct('fits', list('key', 'surfaceId', 'd', 'class', why{:}, source{:}), 'datums', [], ...
    'frames', list('key', 'surfaceId', 'characteristic', 'zone', 'value_mm', 'modifier', 'pattern', 'datumRefs', ...
    why{:}, source{:}), 'classes', list('key', 'surfaceId', 'kind', 'class', why{:}, source{:}), ...
    'surfaces', list('key', 'surfaceId', 'Ra', source{:}), 'removed', list('key', 'list', 'item'), ...
    'noRule', list('surfaceId', 'type', 'reason_tr', 'reason_en'));
kinds = {gbd.cad.drw.ruleKind(part), ''};
if strcmp(kinds{1}, 'gear_shaft')
    kinds = {'gear_shaft', 'shaft', ''};
elseif strcmp(kinds{1}, 'flex_pin')
    kinds = {'flex_pin', 'pin', ''};
end
E = S;
for j = 1:numel(E)
    if strcmp(extra(E(j), 'on'), 'spline')
        E(j).type = 'spline_seat';      % a bore on a splined shaft
    end
end
F = E;                                  % the hole a liner fills has the geometry of a bearing seat
[F(strcmp({F.type}, 'liner_bore')).type] = deal('bearing_seat_housing');
[T.datums, letterOf] = datumsOf(F, R.gdt, kinds);
finish = kinds;
if strcmp(part.kind, 'liner')           % its bore is finished in the housing, like a seat there
    finish = {'liner', 'housing', ''};
end

for j = 1:numel(S)
    s = S(j);
    c = E(j);
    found = false;
    key = [part.id '/' s.id '/'];
    g = F(j);
    rows = rowsFor(R.gdt, g, kinds, R.gdt.value_rule == "none");
    rows = rows(arrayfun(@(i) isPicked(i), rows));
    if ~isempty(rows)
        T.noRule(end + 1) = struct('surfaceId', s.id, 'type', s.type, ...
            'reason_tr', char(R.gdt.explain_tr(rows(1))), 'reason_en', char(R.gdt.explain_en(rows(1))));
        continue
    end

    [i, w] = fitRule(part, s, R.fits, kinds, [key 'fit']);
    if ~isempty(i)
        found = true;
        item = struct('key', [key 'fit'], 'surfaceId', s.id, 'd', s.d, 'class', char(R.fits.class(i)));
        if isfield(s, 'seat') && ~isempty(s.seat)
            item.class = s.seat;            % the design needs a tighter one
        end
        if startsWith(item.class, 'film_')
            item.class = gbd.cad.drw.filmClass(s.d, psiOf(s), extractAfter(item.class, '_'));
        end
        check = @(item) checkFit(part, s, item);
        if isempty(w)
            w = check(item);
        else
            item.class = '';
        end
        settle('fits', withRule(item, R.fits, i), w, check);
    end

    rows = rowsFor(R.gdt, g, kinds, R.gdt.value_rule == ["gear_class", "spline_class"]);
    rows = rows(R.gdt.condition(rows) ~= "inner" | isInner(part, s));
    for i = rows(1:min(1, end))
        found = true;
        kind = char(R.gdt.value_rule(i));
        item = struct('key', [key kind], 'surfaceId', s.id, 'kind', kind, 'class', char(R.gdt.value_arg(i)));
        settle('classes', withRule(item, R.gdt, i), gbd.calc.warn(), @(item) checkClass(part, s, item));
    end

    frames = R.gdt.value_rule == ["fixed", "it_fraction", "gear_runout", "clearance"];
    rows = rowsFor(R.gdt, g, kinds, frames);
    if ~strcmp(c.type, g.type)              % what the hole of a liner has of its own comes first
        rows = [rowsFor(R.gdt, c, kinds, frames), rows];
    end
    own = {T.datums(arrayfun(@(d) any(strcmp(d.surfaceIds, s.id)), T.datums)).letter};
    rows = rows(arrayfun(@(i) isPicked(i), rows) & runsOn(R.gdt.condition(rows).', extra(s, 'bearing')));
    fit = arrayfun(@(i) datumsFit(refsOf(R.gdt.datums(i), letterOf), own, {T.datums.letter}), rows);
    rows = [rows(fit == 1), rows(fit == 0)];
    [~, first] = unique(R.gdt.characteristic(rows), 'stable');
    for i = reshape(rows(first), 1, [])
        name = char(R.gdt.characteristic(i));
        item = struct('key', [key name], 'surfaceId', s.id, 'characteristic', name, ...
            'zone', char(R.gdt.zone(i)), 'value_mm', NaN, 'modifier', modifierOf(R.gdt.modifier(i)), ...
            'pattern', char(R.gdt.pattern(i)), 'datumRefs', {refsOf(R.gdt.datums(i), letterOf)});
        found = true;
        check = @(item) checkFrame(part, s, item, T.datums, R.frame);
        [item.value_mm, w] = valueOf(part, s, item, R.gdt, i, T.classes);
        if isempty(w)
            w = check(item);
        end
        settle('frames', withRule(item, R.gdt, i), w, check);
    end

    [i, w] = finishRule(part, c, R.surface, finish, T.fits, [key 'Ra']);
    if ~isempty(i)
        found = true;
        item = struct('key', [key 'Ra'], 'surfaceId', s.id, 'Ra', NaN);
        if isempty(w)
            item.Ra = R.surface.Ra_um(i);
        end
        settle('surfaces', withRule(item, R.surface, i), w, @(item) checkFinish(part, s, item));
    end

    if ~found
        reason = say('drwtol_norule_reason');
        T.noRule(end + 1) = struct('surfaceId', s.id, 'type', s.type, 'reason_tr', reason{1}, 'reason_en', reason{2});
    end
end
named = regexp(strjoin([{''}, T.frames.datumRefs], '|'), '[^|-]+', 'match');
W = [W, halvesNote(part, T.datums)];
T.datums = T.datums(ismember({T.datums.letter}, named));
for o = changes(~[changes.used])
    W(end + 1) = gbd.calc.warn('override_unknown', o.key, 'warning', say('drwtol_unknown_msg'), ...
        say('drwtol_unknown_action')); %#ok<AGROW>
end
W = [W, basisNote(part, T.fits), largeNote(part, T.fits)];

    function yes = isPicked(i)
        % The rule of the row i of R.gdt is for this surface among those of its type.
        yes = any(strcmp({E(picked(F, g.type, R.gdt.pick(i), T.datums, letterOf)).id}, s.id));
    end

    function settle(where, item, w, check)
        % One proposal into its list: as the user changed it where that is allowed, else as
        % the rule has it when nothing (w) speaks against it.
        k = find(strcmp({changes.key}, item.key), 1);
        if ~isempty(k)
            changes(k).used = true;
            if changes(k).remove
                T.removed(end + 1) = struct('key', item.key, 'list', where, 'item', item);
                return
            end
            changed = item;
            for f = intersect(fieldnames(changes(k).to), fieldnames(item)).'
                changed.(f{1}) = changes(k).to.(f{1});
            end
            if ~isequaln(changed, item)
                refused = check(changed);
                if isempty(refused)
                    by = say('drwtol_source_user', item.ruleId);
                    [changed.source_tr, changed.source_en, changed.origin] = deal(by{:}, 'kullanıcı');
                    T.(where)(end + 1) = changed;
                    return
                end
                [refused.severity] = deal('error');
                W = [W, refused];
            end
        end
        if isempty(w)
            T.(where)(end + 1) = item;
        else
            W = [W, w];
        end
    end
end

% ---------------------------------------------------------------- the rules of a surface

function rows = rowsFor(rules, s, kinds, which)
% The rows for the type of the surface and the kinds of the part, in the order of the kinds.
rows = zeros(1, 0);
for kind = kinds
    here = find(any(which, 2) & rules.surface_type == s.type & rules.part_kind == kind{1});
    rows = [rows, here.']; %#ok<AGROW>
end
end

function x = datumsFit(refs, own, have)
% 1 for a frame whose datums the part has, 0 where one is missing, -1 where the surface would be
% measured from itself: it is the datum, or all there is of a common one.
letters = regexp(strjoin([{''}, refs], '|'), '[^|-]+', 'match');
x = double(all(ismember(letters, have)));
if any(ismember(refs, own)) || x == 0 && any(ismember(letters, own))
    x = -1;
end
end

function yes = runsOn(condition, bearing)
% A rule for rolling elements holds unless the bearing is known to be a plain one, a rule for
% plain bearings only where it is.
plain = strcmp(bearing, 'plain');
yes = condition == "" | condition == "rolling" & ~plain | condition == "plain" & plain;
end

function item = withRule(item, rules, i)
% The source of a proposal, and why its rule is there where the file says so.
if ismember('explain_tr', rules.Properties.VariableNames)
    item.explain_tr = char(rules.explain_tr(i));
    item.explain_en = char(rules.explain_en(i));
end
item.ruleId = char(rules.id(i));
item.source_tr = char(rules.source_tr(i));
item.source_en = char(rules.source_en(i));
item.origin = 'kural';
end

function [i, w] = fitRule(part, s, rules, kinds, key)
% The row of the fit of a surface, [] when no rule is for it. Where only the bearing is not
% known or the diameter lies outside the rules, a row that comes near and the warning.
w = gbd.calc.warn();
i = [];
if strcmp(extra(s, 'on'), 'spline')
    return
end
rows = rowsFor(rules, s, kinds, rules.role == "proposal");
ring = struct('bearing_seat_shaft', 'rotating_inner', 'bearing_seat_housing', 'stationary_outer');
if isfield(ring, s.type)
    rows = rows(matches(rules.condition(rows), [ring.(s.type), "any"]));
end
if isempty(rows)
    return
end
if strcmp(s.type, 'pin_seat') && strcmp(kinds{1}, 'flex_pin')
    rows = pressed(part, s, rules, rows);
end
bearing = extra(s, 'bearing');
unknown = isempty(bearing) && ~any(rules.bearing(rows) == "");
if strcmp(bearing, 'qj') && ~any(rules.bearing(rows) == "qj")
    bearing = 'ball';
end
if ~unknown
    rows = rows(matches(rules.bearing(rows), ["", bearing]));
end
levels = {extra(s, 'load')};            % a heavy load without a row takes the normal one
if ~strcmp(levels{1}, 'light')
    levels = {levels{1}, 'normal'};
end
[lo, hi] = deal(rules.d_over(rows).', rules.d_upto(rows).');
for level = levels
    i = rows(find(s.d > lo & s.d <= hi & matches(rules.load(rows), ["", level{1}]).', 1));
    if ~isempty(i)
        break
    end
end
if ~isempty(i) && unknown
    msg = 'drwtol_fit_bearing_msg';
    if strcmp(s.type, 'raceway')
        msg = 'drwtol_rolling_msg';
    end
    w(1) = gbd.calc.warn('bearing_unknown', key, 'warning', say(msg, placeOf(part, s)), ...
        say('drwtol_fit_bearing_action', classExample(part, s)));
elseif isempty(i) && ~isempty(rows)
    [~, k] = min(max(lo - s.d, s.d - hi));
    i = rows(k);
    if s.d <= lo(k)
        action = say('drwtol_fit_range_up', lo(k), classExample(part, s));
    else
        action = say('drwtol_fit_range_down', hi(k), classExample(part, s));
    end
    w(1) = gbd.calc.warn('fit_range', key, 'warning', say('drwtol_fit_range_msg', placeOf(part, s), s.d), action);
end
end

function rows = pressed(part, s, rules, rows)
% The seat of a flexible pin: the class that its strength calculation has chosen, by its lower limit.
dev = part.params(strcmp({part.params.name}, 'seat_dev')).value;
for i = rows
    [~, lower] = gbd.std.iso286.limits(s.d, char(rules.class(i)));
    if abs(lower - dev) < 0.5
        rows = i;
        return
    end
end
end

function [i, w] = finishRule(part, s, rules, kinds, fits, key)
% The row of the finish of a surface, [] when no rule is for it. Where the bearing or the
% grade of the fit is missing, or no row has that grade and diameter, the first row and the
% warning.
w = gbd.calc.warn();
bearing = extra(s, 'bearing');
rows = rowsFor(rules, s, kinds, true(height(rules), 1));
rows = rows(runsOn(rules.condition(rows).', bearing));
grade = "";
fit = fits(strcmp({fits.surfaceId}, s.id));
if ~isempty(fit)
    grade = "IT" + gbd.std.iso286.parseClass(fit.class).grade;
end
here = matches(rules.grade(rows), ["", grade]).' & ~(s.d <= rules.d_over(rows).' | s.d > rules.d_upto(rows).');
i = rows(find(here, 1));
if isempty(i) && ~isempty(rows)
    i = rows(1);
    w(1) = gbd.calc.warn('Ra_value', key, 'warning', say('drwtol_ra_rule_msg', placeOf(part, s)), say('drwtol_ra_rule_action'));
elseif ~isempty(i) && rules.condition(i) == "rolling" && isempty(bearing)
    w(1) = gbd.calc.warn('bearing_unknown', key, 'warning', say('drwtol_rolling_msg', placeOf(part, s)), say('drwtol_ra_action'));
end
end

function rows = picked(S, type, how, datums, letterOf)
% The surfaces of a type a rule picks (gbd.cad.drw.rules), their places in S. Where datums are
% chosen, without the last two arguments, the seats of four-point contact bearings go last, and
% are no ends where two others are there.
rows = find(strcmp({S.type}, type));
how = char(how);
if nargin < 4
    loose = arrayfun(@(k) strcmp(extra(S(k), 'bearing'), 'qj'), rows);
    rows = [rows(~loose), rows(loose & ~(strcmp(how, 'ends') & nnz(~loose) > 1))];
end
off = arrayfun(@(k) norm(S(k).center - mainAxis(S)) > 1e-6, rows);
switch how
    case 'first'
        rows = rows(1:min(1, end));
    case 'ends'
        [~, order] = sort([S(rows).z0]);
        rows = rows(order);
        rows(2:end - 1) = [];
    case 'on_axis'
        rows = rows(~off);
    case 'off_axis'
        rows = rows(off);
    case 'all'
    otherwise                           % id:<id> or datum:<letter>
        if startsWith(how, 'id:')
            ids = {extractAfter(how, 'id:')};
        else
            d = datums(strcmp({datums.letter}, letterOf(extractAfter(how, 'datum:'))));
            ids = [{''}, d.surfaceIds];
        end
        rows = rows(ismember({S(rows).id}, ids));
end
end

function c = mainAxis(S)
% The main axis of a part [x y]: its own, for a half of a housing without a seat there that of
% its first seat.
c = [0 0];
seats = S(ismember({S.type}, {'bearing_seat_housing', 'liner_bore', 'ring_seat'}));
if ~isempty(seats) && ~any(arrayfun(@(s) norm(s.center) < 1e-6, seats))
    c = seats(1).center;
end
end

% ---------------------------------------------------------------- datums

function [D, letterOf] = datumsOf(S, rules, kinds)
% The datums of the part, and letterOf, the letter of each name the rules of its kinds use.
D = list('letter', 'surfaceIds', 'kind', 'of', 'explain_tr', 'explain_en', 'ruleId', 'source_tr', 'source_en', 'origin');
isDatum = rules.value_rule == "datum";
mine = matches(rules.part_kind, string(kinds));
used = [rules.value_arg(isDatum & mine); rules.datums(mine); extractAfter(rules.pick(mine & startsWith(rules.pick, "datum:")), ":")];
names = unique(regexp(char(strjoin(used.', '|')), '[A-Z]', 'match'));
letters = gbd.cad.drw.datumLetters(numel(names));
letterOf = containers.Map('KeyType', 'char', 'ValueType', 'char');
for k = 1:numel(names)
    letterOf(names{k}) = letters{k};
end
type = {'plane', 'axis'};
of = {'', 'PD'};
for kind = kinds
    for i = find(isDatum & rules.part_kind == kind{1}).'
        at = picked(S, rules.surface_type(i), rules.pick(i));
        at = at(~ismember({S(at).id}, [{''}, D.surfaceIds]));
        want = cellfun(@(n) letterOf(n), cellstr(split(rules.value_arg(i), '-')), 'UniformOutput', false);
        if any(ismember(want, {D.letter}))
            continue                    % a rule before it gives the datum
        end
        for j = 1:min(numel(want), numel(at))
            letter = want{j};
            if rules.pick(i) == "all"
                ids = {S(at).id};       % one datum over all of them
            else
                ids = {S(at(j)).id};
            end
            item = struct('letter', letter, 'surfaceIds', {ids}, 'kind', type{1 + isfinite(S(at(j)).d)}, ...
                'of', of{1 + strcmp(S(at(j)).type, 'spline_seat')});
            D(end + 1) = withRule(item, rules, i); %#ok<AGROW>
        end
    end
end
[~, order] = sort({D.letter});
D = D(order);
end

function refs = refsOf(datums, letterOf)
% The datums of a rule, 'A|B' or 'A-B', with the letters of the part.
refs = cell(1, 0);
if strlength(datums) > 0
    refs = strsplit(char(datums), '|');
    for j = 1:numel(refs)
        refs{j} = strjoin(cellfun(@(n) letterOf(n), strsplit(refs{j}, '-'), 'UniformOutput', false), '-');
    end
end
end

% ---------------------------------------------------------------- values

function [v, w] = valueOf(part, s, item, rules, i, classes)
% The tolerance of a frame rule [mm]; NaN and a warning when it cannot be evaluated.
w = gbd.calc.warn();
v = NaN;
name = placeOf(part, s, item.characteristic);
arg = char(rules.value_arg(i));
if rules.condition(i) == "rolling" && isempty(extra(s, 'bearing'))
    w(1) = gbd.calc.warn('bearing_unknown', item.key, 'warning', say('drwtol_rolling_msg', name), say('drwtol_value_action'));
    return
end
switch rules.value_rule(i)
    case "fixed"
        v = str2double(arg);
    case "gear_runout"
        grade = rules.value_arg(rules.id == arg);
        mine = strcmp({classes.ruleId}, arg) & strcmp({classes.surfaceId}, s.id);
        if any(mine)                    % as the user may have changed it
            grade = classes(mine).class;
        end
        v = gbd.cad.drw.gearRunout(part.gear.d, part.gear.mn, str2double(grade));
    case "clearance"
        v = paramOf(part, 'd_bolt_hole') - paramOf(part, 'd_bolt');
    case "it_fraction"
        d = sizeAt(part, s, rules.value_at(i));
        if isnan(d)
            w(1) = gbd.calc.warn('frame_value', item.key, 'warning', say('drwtol_value_size_msg', name), ...
                say('drwtol_value_action'));
            return
        end
        q = strsplit(arg, '/');
        try
            v = gbd.std.iso286.it(d, q{1}) / 1000;
        catch err
            if ~strcmp(err.identifier, 'gbd:iso286:range')
                rethrow(err)
            end
            w(1) = gbd.calc.warn('frame_value', item.key, 'warning', say('drwtol_value_range_msg', name, d), ...
                say('drwtol_value_range_action'));
            return
        end
        if numel(q) > 1
            v = v / str2double(q{2});
        end
end
end

function d = sizeAt(part, s, where)
% The size an IT width is taken at [mm] (value_at of gbd.cad.drw.rules); NaN when the part
% does not give it.
d = NaN;
switch where
    case "surface"
        d = s.d;
    case "gear"
        d = part.gear.d;
    case "distance"
        d = round(norm(s.center - mainAxis(reshape(part.surfaces, 1, []))), 6);  % pins alike on one circle
    case "length"
        d = s.z1 - s.z0;
    case "circle"
        d = paramOf(part, 'flange_circle_d') / 2;
    case "face"
        d = faceSize(part);
    case "seat"
        for q = reshape(part.surfaces, 1, [])
            if (startsWith(q.type, 'bearing_seat') || strcmp(q.type, 'ring_gap')) && min(abs(s.z0 - [q.z0, q.z1])) < 1e-6
                d = q.d - 2 * strcmp(q.type, 'ring_gap') * gbd.cad.plan.ringGap('qj');      % of the ring itself
            end
        end
end
end

function v = paramOf(part, name)
% A size of the part [mm]; NaN when it has none of the name.
v = [part.params(strcmp({part.params.name}, name)).value, NaN];
v = v(1);
end

function d = faceSize(part)
% The diameter of the flange of a shaft or of the plates of a carrier; for a housing the
% largest size of its joint flange, between two of the arcs of the outline; the outside of a ring
% between two parts.
d = NaN;
switch part.kind
    case {'shaft', 'gear', 'carrier'}
        at = ismember({part.params.name}, {'flange_d', 'plate_d'});
        if any(at)
            d = part.params(at).value;
        end
    case {'spacer', 'retainer'}
        d = part.params(strcmp({part.params.name}, 'D_out')).value;
    case 'housing'
        at = strcmp({part.features.name}, 'Flange');
        if any(at)
            arcs = part.features(at).args.outline;
            arcs = arcs(strcmp({arcs.type}, 'arc'));
            c = vertcat(arcs.c);
            r = arrayfun(@(a) norm(a.p(1, :) - a.c), arcs).';
            d = max(hypot(c(:, 1) - c(:, 1).', c(:, 2) - c(:, 2).') + r + r.', [], 'all');
        end
end
end

function w = basisNote(part, fits)
% What the makers' tables of the bearing fits do not cover, with the key of the first fit.
w = gbd.calc.warn();
if isempty(fits)
    return
end
seats = part.surfaces(startsWith({part.surfaces.type}, 'bearing_seat'));
fits = fits(ismember({fits.surfaceId}, {seats.id}) & strcmp({fits.origin}, 'kural'));
if isempty(fits)
    return
end
what = 'housing';
if ~strcmp(part.kind, 'housing')
    what = 'shaft';
    path = zeros(1, 2);
    if ~isempty(part.profile)
        path = cat(1, part.profile.p);
    end
    if min(path(:, 1)) <= 0             % solid, as the tables have it
        return
    end
end
w(1) = gbd.calc.warn('fit_basis', fits(1).key, 'info', say(['drwtol_basis_' what '_msg'], {part.name_tr, part.name_en}), ...
    say(['drwtol_basis_' what '_action']));
end

function w = largeNote(part, fits)
% A note for each fit whose deviations the app cannot give.
w = gbd.calc.warn();
for f = fits([fits.d] > 500)
    s = part.surfaces(strcmp({part.surfaces.id}, f.surfaceId));
    w(end + 1) = gbd.calc.warn('fit_large', f.key, 'info', say('drwtol_fit_large_msg', placeOf(part, s), f.class), ...
        say('drwtol_fit_large_action')); %#ok<AGROW>
end
end

function w = halvesNote(part, datums)
% What the sheet of a half of a housing does not limit, with the key of the datum of its axis.
w = gbd.calc.warn();
axis = datums(strcmp({datums.kind}, 'axis'));
if strcmp(part.kind, 'housing') && ~isempty(axis)
    w(1) = gbd.calc.warn('housing_halves', [part.id '/' axis(1).surfaceIds{1} '/perpendicularity'], 'info', ...
        say('drwtol_halves_msg', {part.name_tr, part.name_en}), say('drwtol_halves_action'));
end
end

% ---------------------------------------------------------------- checks of a proposal

function w = checkFit(part, s, item)
% A fit: ISO 286 has the class at this diameter, for a hole or a shaft as the surface is. From
% 500 to 3150 mm, where the app has no deviations, the class alone is checked.
w = gbd.calc.warn();
side = {'shaft', 'hole'};
hole = isHole(part, s);
msg = say('drwtol_fit_class_msg', placeOf(part, s));
try
    if gbd.std.iso286.parseClass(item.class).isHole == hole
        msg = say('drwtol_fit_size_msg', placeOf(part, s), item.class, s.d);
        if ~(s.d > 500 && s.d <= 3150)
            gbd.std.iso286.limits(s.d, item.class);
        end
        return
    end
catch err
    if ~startsWith(err.identifier, 'gbd:iso286:')
        rethrow(err)
    end
end
w(1) = gbd.calc.warn('fit_class', item.key, 'warning', msg, say(['drwtol_fit_action_' side{1 + hole}]));
end

function w = checkClass(part, s, item)
% The class of a gear, 1 to 11 of ISO 1328-1, or of a spline, a number and its letter.
w = gbd.calc.warn();
pattern = struct('gear_class', '^([1-9]|1[01])$', 'spline_class', '^\d{1,2}[a-zA-Z]{1,2}$');
if isempty(regexp(item.class, pattern.(item.kind), 'once'))
    w(1) = gbd.calc.warn('class_value', item.key, 'warning', say(['drwtol_' item.kind '_msg'], placeOf(part, s)), ...
        say(['drwtol_' item.kind '_action']));
end
end

function w = checkFrame(part, s, item, datums, rules)
LARGEST = 10;                           % mm, the limit of the geometric tolerance calculator
v = item.value_mm;
if ~(isnumeric(v) && isscalar(v) && isreal(v) && v >= 0 && v <= LARGEST)
    w = gbd.calc.warn('frame_value', item.key, 'warning', ...
        say('drwtol_value_msg', placeOf(part, s, item.characteristic)), say('drwtol_value_action'));
    return
end
[~, w] = gbd.cad.drw.validateFrame(item, datums, rules, s);
where = placeOf(part, s);
for k = 1:numel(w)
    w(k).msg_tr = [where{1} ' – ' w(k).msg_tr];
    w(k).msg_en = [where{2} ' – ' w(k).msg_en];
end
end

function w = checkFinish(part, s, item)
LARGEST = 50;                           % µm, assumption of the app: no machined surface is rougher
w = gbd.calc.warn();
v = item.Ra;
if ~(isnumeric(v) && isscalar(v) && isreal(v) && v > 0 && v <= LARGEST)
    w(1) = gbd.calc.warn('Ra_value', item.key, 'warning', say('drwtol_ra_msg', placeOf(part, s)), say('drwtol_ra_action'));
end
end

function yes = isHole(part, s)
% The surface is a bore. A seat is one in the hub of a carrier, else the outside of a shaft; a
% raceway is one in a planet, else the outside of a pin.
yes = any(strcmp(s.type, {'bearing_seat_housing', 'ring_gap', 'ring_seat', 'liner_bore', 'gear_bore', 'pin_bore', ...
    'bolt_hole', 'dowel_hole'})) ...
    || strcmp(s.type, 'seat') && strcmp(part.kind, 'carrier') || strcmp(s.type, 'raceway') && strcmp(part.kind, 'gear');
end

function c = classExample(part, s)
c = 'k6';
if isHole(part, s)
    c = 'H7';
end
end

% ---------------------------------------------------------------- the changes of the user

function c = changesOf(part, overrides)
% The changes of the proposals of this part: key, remove, used and to, a struct with the new
% values under the names of the proposals.
c = struct('key', {}, 'remove', {}, 'used', {}, 'to', {});
for o = reshape(overrides, 1, [])
    if ~startsWith(char(o.key), [part.id '/'])
        continue
    end
    to = struct();
    for f = {'class', 'value_mm', 'Ra', 'modifier', 'datums'}
        if ~isfield(o, f{1}) || isempty(o.(f{1})) || isnumeric(o.(f{1})) && isscalar(o.(f{1})) && isnan(o.(f{1}))
            continue
        end
        v = o.(f{1});
        switch f{1}
            case 'class'
                to.class = strtrim(char(string(v)));
            case 'modifier'
                to.modifier = modifierOf(v);
            case 'datums'
                v = split(upper(erase(strjoin(reshape(string(v), 1, []), '|'), ' ')), '|');
                to.datumRefs = reshape(cellstr(v(~matches(v, ["NONE", ""]))), 1, []);
            otherwise
                to.(f{1}) = v;
        end
    end
    remove = isfield(o, 'remove') && isequal(logical(o.remove), true);
    c(end + 1) = struct('key', char(o.key), 'remove', remove, 'used', false, 'to', to); %#ok<AGROW>
end
end

% ---------------------------------------------------------------- small helpers

function t = placeOf(part, s, characteristic)
% The part and its surface in words, with a characteristic after them.
t = gbd.cad.drw.surfaceName(part, s);
if ~isempty(part.name_tr)
    t = {[part.name_tr ', ' t{1}], [part.name_en ', ' t{2}]};
end
if nargin > 2
    t = say('drwtol_name_frame', t, say(['choice_gdt_characteristic_' characteristic]));
end
end

function t = say(varargin)
t = gbd.calc.shared.say(varargin{:});
end

function v = extra(s, field)
% An optional field of a surface, '' when it is not there.
v = '';
if isfield(s, field)
    v = char(s.(field));
end
end

function x = psiOf(s)
% The relative clearance of the plain bearing on a surface.
if isfield(s, 'psi') && ~isempty(s.psi) && ~isnan(s.psi)
    x = s.psi;
else
    x = gbd.arch.stage.plainPlanet().psi;
end
end

function m = modifierOf(x)
m = strtrim(char(x));
if isempty(m)
    m = 'none';
end
end

function s = list(varargin)
% An empty struct array with these fields.
s = reshape(cell2struct(cell(numel(varargin), 0), varargin, 1), 0, 0);
end
