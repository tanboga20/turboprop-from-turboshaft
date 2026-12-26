function C = routeChecks(ops, F)
%ROUTECHECKS Whether the operations of a route can be done in their order.
%   C = gbd.prod.routeChecks(ops, F): ops the operations of gbd.prod.route, F the facts of
%   the part (gbd.prod.facts). C is a list of gbd.calc.check:
%     route        not evaluated: a route without any operation
%     blank        a finding: nothing makes the blank, or it is not made first
%     order        passed: no rule of data/production/route_order.csv is broken
%                  not evaluated: no rule speaks about these operations
%     <rule id>    a finding for each broken rule. Its value is the number (no) of the
%                  operation that stands in the wrong place, its reason says why the order
%                  matters and what to move or add
%   The rules (column rule), for those whose condition holds. An operation may come twice, and
%   the rule says which place counts:
%     order   where both are in the route, the last after is later than the last before: a
%             second grinding needs an inspection behind it, an inspection before does no harm
%     then    the same, and after must be there
%     ahead   as order, and the first after is later than the first before too: superfinishing
%             before the first etching hides the burn, whatever follows
%     first   the same, and before must be there
%     once    the first after is later than the first before; before may come again later: the
%             edges are broken before the hardening, and once more after the grinding
%     early   the same as once, and before must be there: no shot peening without a crack
%             inspection before it, one more after the plating does no harm
%     without the operation after has no place once before is done: T6 is not followed by a
%             stress relief
%     never   the first after is later than the last before: once the surface is hard no hob
%             cuts it, whatever follows

say = @gbd.calc.shared.say;
C = gbd.calc.check();
if isempty(ops)
    word = @(key) say(['production_' key]);
    C = gbd.calc.check('route', say('route_none'), 'not_evaluated', NaN, NaN, '–', ...
        say('route_none_why', word(['kind_' F.kind]), word(['heat_' F.heat]), word(['mfg_' F.mfg])));
    return
end
O = gbd.prod.data('operations');
name = @(op) {char(O.name_tr(O.op == op)), char(O.name_en(O.op == op))};
list = string({ops.op});
no = [ops.no];
raw = ismember(list, O.op(O.stage == "raw"));
if ~any(raw)
    C(end + 1) = gbd.calc.check('blank', say('route_blank'), 'finding', NaN, NaN, '–', say('route_blank_none'));
elseif ~raw(1)
    k = find(raw, 1);
    C(end + 1) = gbd.calc.check('blank', say('route_blank'), 'finding', no(k), NaN, '–', ...
        say('route_blank_late', name(list(k)), no(k), name(list(k))));
end

T = gbd.prod.data('route_order');
n = 0;
for t = table2struct(T).'
    b = no(list == t.before);
    a = no(list == t.after);
    needed = ~isempty(b) && (~isempty(a) || t.rule == "then") || ~isempty(a) && any(t.rule == ["first", "early"]);
    if ~needed || ~gbd.prod.matches(t.when, F)
        continue
    end
    n = n + 1;
    [x, y] = deal(name(t.before), name(t.after));
    why = {char(t.why_tr), char(t.why_en)};
    if t.rule == "without"
        a = a(a > b(1));
        if ~isempty(a)
            C(end + 1) = gbd.calc.check(char(t.id), say('route_order_pair', x, y), 'finding', a(1), NaN, '–', ...
                say('route_order_without', y, a(1), x, b(1), why, y)); %#ok<AGROW>
        end
        continue
    end
    if ~isempty(a) && ~isempty(b)
        [a, b] = wrong(a, b, t.rule);
        if a > b
            continue
        end
    end
    if ~isempty(a) && ~isempty(b)
        at = a;
        reason = say('route_order_broken', y, a, x, b, why, y);
    elseif ~isempty(b)
        at = b(end);
        reason = say('route_order_after', x, at, y, why, y);
    else
        at = a(1);
        reason = say('route_order_before', y, at, x, why, x);
    end
    C(end + 1) = gbd.calc.check(char(t.id), say('route_order_pair', x, y), 'finding', at, NaN, '–', reason); %#ok<AGROW>
end
if n == 0 && ~any(strcmp({C.state}, 'finding'))
    C(end + 1) = gbd.calc.check('order', say('route_order'), 'not_evaluated', NaN, NaN, '–', say('route_order_none'));
elseif ~any(strcmp({C.state}, 'finding'))
    C(end + 1) = gbd.calc.check('order', say('route_order'), 'pass', NaN, NaN, '–', say('route_order_ok', n));
end
end

function [a, b] = wrong(a, b, rule)
% The two places a rule compares: a > b where it is kept.
switch rule
    case 'never'
        [a, b] = deal(a(1), b(end));
    case {'once', 'early'}
        [a, b] = deal(a(1), b(1));
    otherwise
        if any(strcmp(rule, {'ahead', 'first'})) && a(1) < b(1)
            [a, b] = deal(a(1), b(1));
        else
            [a, b] = deal(a(end), b(end));
        end
end
end
