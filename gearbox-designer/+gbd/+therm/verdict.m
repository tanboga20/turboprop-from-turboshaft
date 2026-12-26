function v = verdict(kind, r, name, limit)
%VERDICT What a clearance or a fit at temperature means, in plain words.
%   v = gbd.therm.verdict(kind, r, name)
%   v = gbd.therm.verdict(kind, r, name, limit)
%     kind    'backlash'    r of gbd.therm.backlash: do the teeth keep their backlash?
%             'play'        r of gbd.therm.play: does the bearing keep its clearance?
%             'inner_fit'   r of gbd.therm.play: does the inner ring stay tight on the shaft?
%             'outer_fit'   r of gbd.therm.play: is the outer ring too loose in its seat?
%             'seat'        r of gbd.therm.seat (a liner: boss of gbd.therm.play): does the part
%                           stay tight in its seat without overstressing it?
%             'float'       r of gbd.therm.float: has the shaft room to grow?
%     name    {tr, en}, what the reader calls the gear pair, bearing, part or shaft
%     limit   backlash [mm], play, inner_fit [µm]: the value must be larger, 0 when left out
%             outer_fit: the largest clearance allowed [µm], [] when not known
%             seat: the highest stress allowed in the outer part [MPa], [] when not known
%             float: not used, the room is in r
%   Of the temperatures in r the worst one counts. v has the fields
%     kind, state         'pass', 'finding' or 'not_evaluated' (as gbd.calc.check)
%     value, limit, unit  the worst value and its limit. outer_fit: the largest clearance,
%                         negative while the ring is tight. A seat that is overstressed gives
%                         its stress, any other seat its interference
%     at                  the row of r it comes from
%     msg_tr, msg_en      what is wrong and why it matters, or what is left
%     action_tr, action_en   what to do, with the size of the change; '' when nothing is
%     about_tr, about_en  one sentence that says what the quantity is
%     relation_tr, relation_en, source_tr, source_en   the relation and where it comes from
%     terms               label_tr, label_en, value: what the value is made of at that row;
%                         they add up to it (for a seat to its interference)
%   A value that cannot be judged says why and is never passed. Every text comes from
%   data/strings/expansion.csv.
%   Error gbd:therm:verdict for an unknown kind, or a fit the bearing does not have.

if nargin < 4 || isempty(limit)
    limit = NaN;
    if any(strcmp(kind, {'backlash', 'play', 'inner_fit'}))
        limit = 0;
    end
end
switch kind
    case 'backlash'
        v = judgeBacklash(r, name, limit);
    case 'play'
        v = judgePlay(r, name, limit);
    case 'inner_fit'
        v = judgeInner(seatOf(r.inner, kind), name, limit);
    case 'outer_fit'
        v = judgeOuter(seatOf(r.outer, kind), name, limit);
    case 'seat'
        v = judgeSeat(seatOf(r, kind), name, limit);
    case 'float'
        v = judgeFloat(r, name);
    otherwise
        error('gbd:therm:verdict', 'Unknown kind of clearance: %s.', char(kind));
end
v.kind = kind;
about = struct('backlash', 'backlash', 'play', 'play', 'inner_fit', 'fit', 'outer_fit', 'gap', 'seat', 'fit', ...
    'float', 'float');
relation = struct('backlash', 'external', 'play', 'play', 'inner_fit', 'fit', 'outer_fit', 'fit', 'seat', 'fit', ...
    'float', 'float');
if strcmp(kind, 'backlash') && r.internal
    relation.backlash = 'internal';
end
if strcmp(kind, 'outer_fit') && r.outer.lined
    relation.outer_fit = 'liner';
end
v = put(v, 'about', say(['expansion_about_' about.(kind)]));
v = put(v, 'relation', say(['expansion_relation_' relation.(kind)]));
v = put(v, 'source', say(['expansion_source_' strrep(about.(kind), 'gap', 'fit')]));
v = orderfields(v, {'kind', 'state', 'value', 'limit', 'unit', 'at', 'msg_tr', 'msg_en', 'action_tr', ...
    'action_en', 'about_tr', 'about_en', 'relation_tr', 'relation_en', 'source_tr', 'source_en', 'terms'});
end

% ---------------------------------------------------------------- one function per kind

function v = judgeBacklash(b, name, limit)
[value, k] = lowest(b.j_min);
v = result(value, limit, 'mm', k);
v.terms = [term('at20', b.j20(1)), term('frame', b.terms.frame(k)), term('gear1', b.terms.gear1(k)), ...
    term('gear2', b.terms.gear2(k)), term('ring_seat', b.terms.ring(k))];
if any(isnan(b.dj))
    v = told(v, 'not_evaluated', 'no_value', {name}, {});
elseif isnan(value)
    [~, k] = min(b.dj);
    v = told(v, 'not_evaluated', 'backlash_unknown', {name, near(b.dj(k))}, {});
elseif value > limit
    v = told(v, 'pass', 'backlash_pass', {name, down(value), near(max(b.j_max))}, []);
else
    thinner = (limit - value) / cosd(b.alpha_n);        % from along the normal to the tooth thickness
    v = told(v, 'finding', 'backlash_finding', {name, down(value), near(limit)}, {up(thinner)});
    v = added(v, heat(b.dj(k), 'backlash'));
end
end

function v = judgePlay(p, name, limit)
loss = [p.terms.inner_fit, p.terms.ring, p.terms.roller, p.terms.outer_fit, p.terms.turn];
[~, k] = largest(p.needed);                 % the smallest clearance is where most of it is taken
value = p.c_min(k);
if any(isnan([loss(:).', p.S0]))
    value = NaN;
end
v = result(value, limit, 'µm', k);
taken = [p.terms.inner_fit(k, 1), p.terms.ring(k), p.terms.roller(k), p.terms.outer_fit(k, 1), p.terms.turn(k)];
ids = {'inner_fit', 'ring_temp', 'roller_temp', 'outer_fit', 'raceway_turn'};
v.terms = [term('S0', p.S0(1)), term(ids{1}, -taken(1)), term(ids{2}, -taken(2)), term(ids{3}, -taken(3)), ...
    term(ids{4}, -taken(4))];
if taken(5) ~= 0
    v.terms(end + 1) = term(ids{5}, -taken(5));
end
if any(isnan(loss(:)))
    v = told(v, 'not_evaluated', 'play_no_fit', {name}, {});
elseif isnan(value)
    v = told(v, 'not_evaluated', 'play_unknown', {name, up(max(p.needed(k), 0))}, ...
        {up(max(p.needed(k) + limit, 0))});
elseif value > limit
    v = told(v, 'pass', 'play_pass', {name, down(value), near(max(p.c_max))}, []);
else
    v = told(v, 'finding', 'play_finding', {name, down(value), near(limit)}, {up(p.needed(k) + limit)});
    [most, j] = max(taken);
    if most > 0
        v = added(v, say('expansion_play_cause', say(['expansion_term_' ids{j}]), near(most)));
    end
end
end

function v = judgeInner(s, name, limit)
[value, k] = lowest(s.I(:, 1));
v = result(value, limit, 'µm', k);
v.terms = fitTerms(s, k);
if isnan(value)
    v = told(v, 'not_evaluated', 'inner_fit_unknown', {name}, {});
elseif value > limit
    v = told(v, 'pass', 'inner_fit_pass', {name, down(value)}, []);
else
    v = told(v, 'finding', 'inner_fit_finding', {name, down(value), near(limit)}, {up(limit - value)});
    if s.change(k) < 0 || s.turn(k) == 0
        v = added(v, heat(s.change(k), 'fit'));
    end
    if s.turn(k) < 0
        v = added(v, say('expansion_fit_turn', up(-s.turn(k))));
    end
end
end

function v = judgeOuter(s, name, limit)
% The value is the largest clearance; negative while the ring is tight.
[value, k] = largest(-s.I(:, 1));
v = result(value, limit, 'µm', k);
v.terms = fitTerms(s, k);
for j = 1:numel(v.terms)
    v.terms(j).value = -v.terms(j).value;
end
if isnan(value)
    v = told(v, 'not_evaluated', 'outer_fit_unknown', {name}, {});
elseif value <= 0
    v = told(v, 'pass', 'outer_fit_tight', {name, down(-value)}, []);
elseif isnan(limit)
    v = told(v, 'not_evaluated', 'outer_fit_no_limit', {name, up(value)}, {});
elseif value <= limit
    v = told(v, 'pass', 'outer_fit_pass', {name, up(value), near(limit)}, []);
elseif ~s.lined && -s.change(k) > value - limit
    v = told(v, 'finding', 'outer_fit_finding', {name, up(value), near(limit)}, {}, 'outer_fit_liner');
else
    act = {'outer_fit_finding', 'outer_fit_lined'};
    v = told(v, 'finding', 'outer_fit_finding', {name, up(value), near(limit)}, {up(value - limit)}, act{1 + s.lined});
end
end

function v = judgeSeat(s, name, limit)
[left, k] = lowest(s.I(:, 1));
[stress, k2] = largest(s.eq_outer(:, 2));
least = max([s.fit(1) - s.I(:, 1) ./ s.per_um; 0]);         % the interference at 20 °C that just holds
strain = s.eq_outer(:, 2);
open = s.I(:, 2) < 0;                       % no stress yet, but some clearance to close first
strain(open) = strain(open) + s.I(open, 2) * s.eq_per_um;
most = s.fit(2) + min((limit - strain) / s.eq_per_um);      % and the one that reaches the stress limit
v = result(left, 0, 'µm', k);
v.terms = fitTerms(s, k);
loose = left <= 0;
broken = stress > limit;
if broken
    v = result(stress, limit, 'MPa', k2);
    v.terms = fitTerms(s, k2, 2);
end
if isnan(left) || isnan(stress)
    v = told(v, 'not_evaluated', 'seat_unknown', {name}, {});
elseif (loose || broken) && ~isnan(limit) && least + diff(s.fit) >= most
    msg = {'seat_loose', {name, down(left)}};
    if broken
        msg = {'seat_broken', {name, up(stress), near(limit)}};
    end
    v = told(v, 'finding', msg{1}, msg{2}, {up(least), down(max(most, 0))}, 'seat_no_fit');
elseif broken
    v = told(v, 'finding', 'seat_broken', {name, up(stress), near(limit)}, {down(most)});
elseif loose
    v = told(v, 'finding', 'seat_loose', {name, down(left)}, {up(least)});
    v = added(v, heat(s.change(k), 'fit'));
elseif isnan(limit)
    v = told(v, 'not_evaluated', 'seat_no_limit', {name, down(left), up(stress)}, {});
else
    v = told(v, 'pass', 'seat_pass', {name, down(left), up(stress), near(limit)}, []);
end
end

function v = judgeFloat(f, name)
[need, k] = largest(abs(f.travel));
room = f.margin(k) + need;
v = result(need, room, 'mm', k);
v.terms = [term('shaft', f.shaft(k)), term('housing', -f.housing(k))];
if f.travel(k) < 0
    for j = 1:2
        v.terms(j).value = -v.terms(j).value;
    end
end
if isnan(need)
    v = told(v, 'not_evaluated', 'no_value', {name}, {});
elseif isnan(room)
    v = told(v, 'not_evaluated', 'float_unknown', {name, up(need)}, {up(need)});
elseif need <= room
    v = told(v, 'pass', 'float_pass', {name, up(need), near(room)}, []);
else
    v = told(v, 'finding', 'float_finding', {name, up(need), near(room)}, {up(need)});
end
end

% ---------------------------------------------------------------- helpers

function [value, k] = largest(x)
% The largest value and the first place that has it: two states that differ by less than the
% calculation can tell are the same, so the earlier one is always named.
[value, k] = max(x, [], 'includenan');
if ~isnan(value)
    k = find(x >= value - 1e-9 * max(1, abs(value)), 1);
end
end

function [value, k] = lowest(x)
[value, k] = largest(-x);
value = -value;
end

function v = result(value, limit, unit, k)
v = struct('kind', '', 'state', '', 'value', value, 'limit', limit, 'unit', unit, 'at', k);
end

function v = told(v, state, key, values, act, actKey)
% The message key filled with values; act the values of its action, [] for no action.
v.state = state;
v = put(v, 'msg', say(['expansion_' key], values{:}));
if nargin < 6
    actKey = key;
end
action = {'', ''};
if iscell(act)
    action = say(['expansion_' actKey '_action'], act{:});
end
v = put(v, 'action', action);
end

function v = added(v, text)
% One more sentence at the end of the message.
v.msg_tr = strtrim([v.msg_tr ' ' text{1}]);
v.msg_en = strtrim([v.msg_en ' ' text{2}]);
end

function t = heat(change, what)
% What the temperature did: it took some of the clearance or fit, or it was not the cause.
if change < 0
    t = say(['expansion_' what '_heat'], up(-change));
else
    t = say('expansion_not_heat');
end
end

function t = fitTerms(s, k, column)
if nargin < 3
    column = 1;
end
t = [term('at20', s.fit(column)), term('heat', s.change(k))];
if s.turn(k) ~= 0
    t(end + 1) = term('ring_turn', s.turn(k));
end
push = s.I(k, column) - s.fit(column) - s.change(k) - s.turn(k);
if abs(push) > 1e-9 * max(1, abs(s.I(k, column)))
    t(end + 1) = term('ring_push', push);
end
end

function t = term(id, value)
label = say(['expansion_term_' id]);
t = struct('label_tr', label{1}, 'label_en', label{2}, 'value', value);
end

function s = seatOf(s, kind)
if isempty(s)
    error('gbd:therm:verdict', 'This bearing has no seat for %s.', kind);
end
end

function v = put(v, field, text)
v.([field '_tr']) = text{1};
v.([field '_en']) = text{2};
end

function t = near(x)
t = written(x, 'nearest');
end

function t = up(x)
t = written(x, 'up');
end

function t = down(x)
t = written(x, 'down');
end

function t = written(x, direction)
% Three digits in the format of each language, a bound rounded to its safe side.
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', direction), ...
    gbd.ui.fmt(x, 'en', 'Significant', 3, 'Round', direction)};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
