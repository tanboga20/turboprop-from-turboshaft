function D = changes(a, b)
%CHANGES What is different between the full checks of two designs.
%   D = gbd.audit.changes(a, b): a and b of gbd.audit.run, a for the present design and b for the one beside
%   it; [] for a design that was not checked. D has the fields
%     both      whether both were checked
%     counts    2x3: how many conditions are met, not met and not evaluated, a row per design
%     worse     conditions b does not meet or cannot be judged for, while a does better, 1xK struct array:
%               id, name_tr, name_en, was and now (the states of gbd.audit.row)
%     better    the same the other way round
%     unread    how many conditions a has judged and b has not reached, as its check was stopped
%     gears     1xK struct array per kind of gear either design has: name_tr, name_en, and old and new, its
%               element of A.gears (gbd.audit.gearRows), [] where the design has no such gear
%   A condition with a remedy ('cured') counts as met. A condition is left out of worse and better where one of
%   the two designs has nothing to judge.

none = struct('id', {}, 'name_tr', {}, 'name_en', {}, 'was', {}, 'now', {});
D = struct('both', ~isempty(a) && ~isempty(b), 'counts', [count(a); count(b)], 'worse', none, 'better', none, ...
    'unread', 0, 'gears', pairs(gearsOf(a), gearsOf(b)));
if ~D.both
    return
end
for r = b.rows
    old = a.rows(strcmp({a.rows.id}, r.id));
    if isempty(old) || ~judged(old)
        continue
    elseif strcmp(r.state, 'not_evaluated') && strcmp(r.cause, 'stopped')
        D.unread = D.unread + 1;
    elseif judged(r) && rank(r) ~= rank(old)
        c = struct('id', r.id, 'name_tr', r.name_tr, 'name_en', r.name_en, 'was', old.state, 'now', r.state);
        if rank(r) < rank(old)
            D.worse(end + 1) = c;
        else
            D.better(end + 1) = c;
        end
    end
end
end

function n = count(A)
% Conditions met, not met and not evaluated.
n = NaN(1, 3);
if ~isempty(A)
    n = [A.counts.pass + A.counts.cured, A.counts.fail, A.counts.not_evaluated];
end
end

function tf = judged(r)
% Whether the design has what the condition is about: a verdict, or the reason why there is none.
tf = any(strcmp(r.state, {'pass', 'cured', 'fail'})) ...
    || strcmp(r.state, 'not_evaluated') && any(strcmp(r.cause, {'data', 'error'}));
end

function n = rank(r)
n = 1 + strcmp(r.state, 'not_evaluated') + 2 * any(strcmp(r.state, {'pass', 'cured'}));
end

function G = gearsOf(A)
G = [];
if ~isempty(A) && isfield(A, 'gears')                % checks of an earlier version have none
    G = A.gears;
end
end

function P = pairs(a, b)
% The gears of both designs, those of the present one first.
P = struct('name_tr', {}, 'name_en', {}, 'old', {}, 'new', {});
for g = reshape(a, 1, [])
    P(end + 1) = struct('name_tr', g.name_tr, 'name_en', g.name_en, 'old', g, 'new', []); %#ok<AGROW>
    if ~isempty(b)
        P(end).new = b(strcmp({b.id}, g.id));
    end
end
for g = reshape(b, 1, [])
    if isempty(a) || ~any(strcmp({a.id}, g.id))
        P(end + 1) = struct('name_tr', g.name_tr, 'name_en', g.name_en, 'old', [], 'new', g); %#ok<AGROW>
    end
end
end
