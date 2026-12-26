function res = settle(res, progress, options, w)
%SETTLE A design whose shafts, bearings, oil and materials agree with its temperatures.
%   res = gbd.size.settle(res) for a gbd.run result: first gbd.size.withRunning, which gives each
%   bearing its clearance class and its temperature at each step of the mission. Both shorten the
%   life of a bearing. Where no bearing of the catalogue for the bore lasts any more
%   (gbd.calc.bearing.choose), or where no fit keeps its warm inner ring tight on the shaft
%   (gbd.size.seatOf), the shaft needs at least the next bore at which one does. The design is
%   then built again with these least diameters (gbd.run, 'LeastBore') and its temperatures are
%   calculated again, ROUNDS(1) times at most. It keeps its teeth, and nothing is searched ('Keep' of gbd.run).
%   Only when it does not stand with its needs any more, its arrangement is searched again with what
%   its planet bearings and its span need. The other arrangements wait for the end (private/lighterHot). The step 'layout.sizes' of its trace names the cause and
%   the life before. A planet bearing is part of its gear: where one does not last, the teeth are
%   chosen again for its temperatures and its clearance (gbd.size.hotPlanets). res.R.sized.planets
%   then has per stage that failed its name {tr, en}, the teeth before and after (from and to: z of
%   sun, planet and ring, m and b [mm]) and life, before, after and asked for [h].
%   Where the chosen bearings of the propeller shaft do not fit into the distance the shaft was
%   calculated with, that distance grows in the same way: res.R.sized.span has it and the one before
%   [mm]. A place no bore cures keeps its bearing, and the check of the design says so.
%   Once shafts and bearings hold, the housing: where its oil would touch the gears before it gets to an
%   outlet, its diameter grows by the least step that lets it run off (gbd.cad.oil.sumpRoom), and
%   res.R.sized.sump has this growth [mm]. Teeth that no
%   oil and no hard layer saves are replaced by those of the next lightest design whose teeth hold
%   (gbd.size.otherTeeth), which is then settled in the same way; res.R.sized.teeth says why. They
%   are asked first, so that no shaft is settled for teeth that go, and once more at the end.
%   Where the search for a goal found nothing better than the lightest design (res.goal), that design
%   is settled as the run for the least mass settles it, and res.goal stays.
%   The materials: a design shows what they do in it (gbd.mat.review): masses, temperatures, findings of the
%   heat treatment, the tilt of the planet pins. Where the app would now take another one, the design is run
%   again with it, MORE times at most, with the teeth it has. Its shafts stay too, or begin anew where the
%   material changes a number of the calculation. This is asked once before the bearings are settled, with
%   the temperatures of the design as it was found, for most changes show there. Only the answer of the
%   settled design is kept. A grade that only an earlier state of the design refused is tried once more at
%   the end, and taken when the design stands by it at its temperatures. A material of the user is never exchanged. res.materials then holds the choice with these
%   values, and res.R.sized.materials what gbd.mat.review gave.
%   Apart from that res comes back with its inputs, their sources and its goal as they were. A result
%   without a design comes back as it is.
%   With a fixed face width ratio a search takes seconds, and the complete proof (goal_proof) compares every
%   design with the final materials. There each round searches all arrangements again. Where another one is
%   then lighter, that one is shown and gets its own rounds.
%   res.R.sized.searched is the mass [kg] the design had
%   before its temperatures were known: the masses of a search are such ones.
%   A run of a later round may show another design, with the needs of the one before: that one is settled
%   once more with its own needs. The masses of the designs left out are of such a search too: where the
%   design got heavier, those that may now be lighter are settled as well, and the lightest is taken
%   (private/lighterHot; res.R.sized.hot). In an automatic run the design of every other arrangement is
%   settled beside it, so that res.candidates compares masses of one kind: the arrangement shown is the first,
%   the others follow by their masses at their temperatures, and one that does not hold there has no rank and
%   says why.
%   res.R.sized.least is what the design shown was run with: the least diameters its shafts need, its span
%   and what its planet bearings run at (the option 'LeastBore' of gbd.run). res.R.sized.search is what the search
%   over every face width that found it was run with: least, in the same form, and grades, the materials
%   the app had chosen.
%   With a fourth input w, what gbd.size.written wrote of a settled design, res is a run with the needs and the
%   materials of w (gbd.size.rebuild makes it). It is not settled again: its temperatures are
%   calculated, and it gets the reasons that w holds.
%   progress, when it is given, is a function f(code, k, K) as the option 'Progress' of gbd.run: it gets the
%   words of each run of the search, and before each part of the settling
%     'size_heat', n        the n-th calculation of the temperatures of a design
%     'size_grades', n      n grades of its materials were compared
%     'size_teeth', n       a design whose teeth hold is searched for (gbd.size.otherTeeth)
%     'size_round_<why>'    the design is calculated anew: shafts (they or the bearings need more room at
%                           their temperatures), sump (the housing grows so that its oil runs off),
%                           materials (another one suits), teeth (other ones), own
%                           (its own needs alone), lighter (another design that may stay lighter), others
%                           (the other arrangements for the list, private/lighterHot)
%   K is NaN with them, and n NaN where there is nothing to count (gbd.ui.progressText has the words). An
%   error it raises stops the settling and goes on to the caller. options is a cell of further options for
%   each run of the search (gbd.run), {} for none. 'Below', a mass [kg], is one of the settling itself: a
%   design that its shafts make as heavy as that is of no use to the caller, it is left there and res.ok is
%   false. With it no other design is settled, with Inf the design is settled to its end by itself.
%   An accessory gearbox in res (res.agb) is left out where a shaft changed: it has to be
%   calculated for the new design. The check of a design (gbd.audit.run) never changes a shaft: it takes the design as
%   it is shown.

ROUNDS = [3 2];                             % for shafts and bearings, for the housing
WHY = {'shafts', 'sump'};
MORE = 2;
if nargin < 2 || isempty(progress)
    progress = @(varargin) [];
end
if nargin < 3
    options = {};
end
if nargin > 3 && ~isempty(w)
    res = asWritten(gbd.size.withRunning(res, progress), w, progress);
    return
end
if lightestAnyway(res)                      % settled as the run for the least mass, without its search again
    asked = res;
    [res.params.objective, res.goal] = deal('min_mass', []);
    has = isfield(res.params, 'goal_proof');
    if has
        res.params.goal_proof = 'part';     % the complete proof is for the lightest design alone
    end
    res = gbd.size.settle(res, progress, options);
    [res.params.objective, res.goal] = deal(asked.params.objective, asked.goal);
    if has
        res.params.goal_proof = asked.params.goal_proof;
    end
    return
end
list = [];                                  % the designs its search found nearly as light
if isfield(res, 'near')
    list = res.near;
end
[by, options] = takenOut(options, 'Seen');  % what a design showed that led to the materials of res
[below, options] = takenOut(options, 'Below');
if ~isfield(res, 'R') || isempty(gbd.arch.parts(res).arch)
    res = gbd.size.withRunning(res);
    return
end
found = struct('least', struct('arch', res.arch), 'grades', gradesOf(res));     % the search that found res
start = res;
if chooses(res)                             % most changes of a material show before its bearings are settled
    [res, seen, changed, anew, least] = otherGrades(res, [], found.least, found.least, options, progress);
    if changed
        by = seen;
    end
    if anew || changed && sameSearch(start, seen)
        found = struct('least', least, 'grades', gradesOf(res));
    end
end
res = gbd.size.withRunning(res, progress);
start = res;
state = 'none';
if isempty(below)
    [res, state, cold] = newTeeth(res, progress, [options, {'Seen', by}]);
end
if strcmp(state, 'new')
    was = struct('start', start, 'rounds', {{start}}, 'alone', [], 'compared', {{}}, 'cold', cold);
    res = listed(lighterHot(res, was, progress, [options, {'Seen', by}]), list);
    return
end
% per arrangement shown so far: its least diameters, its planet bearings before the first change,
% the mass its search gave it and the designs that asked for these diameters
asked = struct(res.arch, {fresh(res)});
[least, first, searched, askers] = asked.(res.arch){:};
rounds = {start};                           % every run of the search
compared = {};                              % the designs whose needs, and no others, a run gave to all designs
shown = least;                              % the needs the design res was run with
seen = [];                                  % what the design shows of its materials
[left, more, looked] = deal(ROUNDS, MORE, false);
while true
    own = gbd.calc.shared.oneDesign(res);
    planets = gbd.size.planetLives(own);
    if isempty(first)
        first = planets;
    end
    next = leastSpan(own, planetNeeds(own, leastBores(own, least), planets));
    k = 1;
    if left(1) == 0 || isequal(next, least)     % nothing more for the shafts: can the oil run off?
        k = 2;
        next = leastSump(own, least, left(2) > 0);
    end
    if ~isequal(next, least)
        left(k) = left(k) - 1;
        least = next;
        askers{end + 1} = nameOf(res); %#ok<AGROW>
        progress(['size_round_' WHY{k}], NaN, NaN);
        [r, least, anew] = again(res, least, true, [{'Seen', by}, options], progress);
        if isscalar(askers) && (anew || ~keepsSearch(res))
            compared(end + 1) = askers; %#ok<AGROW>
        end
        if anew && r.ok
            [searched, found] = deal(gbd.arch.massOf(r.R.best), struct('least', least, 'grades', gradesOf(r)));
        end
        if ~r.ok
            [~, seen] = otherGrades(res, seen, least, least, [], progress);
            break
        elseif gbd.arch.massOf(r.R.best) >= below
            [res, res.ok] = deal(r, false);
            res.R.sized.least = least;
            return
        elseif ~strcmp(r.arch, res.arch)    % its larger shafts make another arrangement the lighter one
            asked.(res.arch) = {least, first, searched, askers};
            if ~isfield(asked, r.arch)
                asked.(r.arch) = fresh(r);
                left = ROUNDS;
            end
            [least, first, searched, askers] = asked.(r.arch){:};
        end
    else                                    % shafts and bearings hold: the materials
        if more == 0
            seen = gbd.mat.review(res, seen, progress);
            break
        end
        [r, seen, changed, anew, needs, own] = otherGrades(res, seen, least, found.least, options, progress);
        if ~changed && ~looked              % a grade that only an earlier state of the design refused may hold now
            looked = true;
            [r, changed, anew, needs] = withGrades(res, own, least, found.least, options, progress);
            if changed
                [r, own, changed] = standsBy(r, own, progress);
                if changed
                    seen = own;
                end
            end
        end
        if ~changed
            break
        end
        [by, more] = deal(seen, more - 1);
        if ~anew && isequal(found.grades, gradesOf(res)) && sameSearch(res, seen)
            found.grades = gradesOf(r);     % the search is the same with these
        end
        if anew                             % a new search: its shafts begin anew
            asked = struct(r.arch, {fresh(r)});
            [~, first, searched, askers] = asked.(r.arch){:};
            if ~isequal(needs, struct('arch', r.arch))
                askers{end + 1} = nameOf(res); %#ok<AGROW>
            end
            [least, left, found] = deal(needs, ROUNDS, struct('least', needs, 'grades', gradesOf(r)));
        elseif ~isequal(needs, least)
            [least, left] = deal(needs, ROUNDS);
        end
    end
    res = gbd.size.withRunning(r, progress);
    shown = least;
    rounds{end + 1} = res; %#ok<AGROW>
end
res.R.sized.searched = searched;
res.R.sized.least = shown;
if isempty(res.choice) && keepsSearch(res)
    res.R.sized.search = found;
end
if isfield(least, 'planets') && ~isempty(first)
    res.R.sized.planets = whatChanged(first, gbd.size.planetLives(res));
end
if ~isempty(seen)
    res = withMaterials(res, seen);
end
if strcmp(state, 'hold')                    % with other shafts and warmer planets they may not
    [res, state, cold] = newTeeth(res, progress, [options, {'Seen', by}], least);
end
if ~isempty(below)
    return
end
if ~strcmp(state, 'new')
    cold = gbd.arch.massOf(start.R.best);
end
alone = [];                                 % what the last design needs, where others asked for more
if ~all(strcmp(askers, nameOf(rounds{end})))
    own = gbd.calc.shared.oneDesign(rounds{end});
    alone = leastSpan(own, planetNeeds(own, leastBores(own, struct('arch', own.arch)), gbd.size.planetLives(own)));
    alone = leastSump(own, alone, true);
end
was = struct('start', start, 'rounds', {rounds}, 'alone', alone, 'compared', {compared}, 'cold', cold);
res = listed(lighterHot(res, was, progress, [options, {'Seen', by}]), list);
end

function res = listed(res, list)
% res with its design in the list of the arrangements, and with the designs that the search before the
% temperatures found nearly as light (gbd.goal.near) and the one it now shows. A later round has other
% materials, and gives every design the needs of the one shown: its masses are of another kind.
res.candidates = withShown(res);
if ~isempty(list)
    res.near = gbd.goal.near(list, res);
end
end

function a = fresh(res)
% What a design begins its settling with: no needs yet but the width its housing already has for its oil,
% without which a further run would make it narrow again; no planet bearings seen, its mass [kg], nobody who
% asked for needs.
least = struct('arch', res.arch);
mm = gbd.arch.layout.sumpGrowth(res.R.in);
if mm > 0
    least.sump = mm;
end
a = {least, [], gbd.arch.massOf(res.R.best), {}};
end

function [x, options] = takenOut(options, name)
% The option of this name, [] without it, and the other ones. 'Seen' is one of gbd.run: the run of a design
% that is there needs it, or the app would choose its materials as for a design nobody has seen yet. 'Below'
% is one of the settling alone.
x = [];
k = find(strcmp(options(1:2:end), name), 1);
if ~isempty(k)
    x = options{2 * k};
    options(2 * k - 1:2 * k) = [];
end
end

function [res, state, cold] = newTeeth(res, progress, options, varargin)
% The design with teeth that hold, settled (state 'new'); as it is when its teeth hold ('hold') or
% when the search finds no others ('none'). With a fourth input, what its settling asked for, its
% planet bearings have to last too. cold is the mass of the design before it is settled [kg].
[state, cold] = deal('none', gbd.arch.massOf(res.R.best));
if ~res.ok || ~isempty(res.choice)
    return
end
[other, fault] = gbd.size.otherTeeth(res, progress, options, varargin{:});
if isempty(fault)
    state = 'hold';
elseif ~isempty(other.choice)               % the design is another one: its shafts begin anew
    [state, cold] = deal('new', gbd.arch.massOf(other.R.best));
    why = other.R.sized.teeth;
    progress('size_round_teeth', NaN, NaN);
    res = gbd.size.settle(other, progress, options);
    why.to.mass = gbd.arch.massOf(res.R.best);
    res.R.sized.teeth = why;
    res = gbd.size.withRunning(res);        % nothing is calculated again: its step says why
end
end

function tf = lightestAnyway(res)
% Whether the search for another goal than the mass, without conditions, found nothing better than
% the lightest design, which the run then shows.
tf = false;
if isfield(res, 'goal') && ~isempty(res.goal) && isempty(res.choice) && ~isempty(res.goal.designs)
    q = gbd.goal.spec(res.params);
    tf = res.goal.designs(1).is_reference && ~strcmp(q.goal, 'mass') ...
        && all(isnan([q.eta_min, q.life_min, q.D_max, q.L_max, q.dry_min]));
end
end

function tf = chooses(res)
% Whether the app chooses a material itself.
tf = isfield(res, 'materials') && ~isempty(fieldnames(res.materials)) && ~all(structfun(@(s) s.user, res.materials));
end

function [r, seen, changed, anew, least, own] = otherGrades(res, seen, least, base, options, progress)
% The design run again with the materials the app would take now that it has shown its parts (seen, on top of
% what seen held before; own is what it shows by itself). The other outputs are those of withGrades.
% With [] for options nothing is run, seen alone is asked for.
[r, changed, anew, own] = deal(res, false, false, []);
if ~isfield(res, 'materials') || isempty(fieldnames(res.materials))
    return
end
[seen, own] = gbd.mat.review(res, seen, progress);
if ~isequal(options, [])
    [r, changed, anew, least] = withGrades(res, seen, least, base, options, progress);
end
end

function [r, changed, anew, least] = withGrades(res, seen, least, base, options, progress)
% The design run again with the materials the app takes for what was seen. changed is false and r is res where
% it has them, or where none comes out with them. Materials with other numbers begin with the needs base of
% the search: the shafts may need less with them. anew: the search was made again, without the needs of the
% shafts. least holds the needs of the run.
[r, changed, anew] = deal(res, false, false);
if isempty(seen) || all(strcmp(grades(chosen(res, seen)), grades(res.materials)))
    return
end
progress('size_round_materials', NaN, NaN);
same = sameSearch(res, seen);
if ~same
    least = base;
end
[x, needs, new] = again(res, least, same, [{'Seen', seen}, options], progress);
if x.ok                                     % no design with it: this one stays, with its finding
    [r, changed, anew, least] = deal(x, true, new, needs);
end
end

function [res, seen, tf] = standsBy(res, seen, progress)
% Whether the design res still takes the materials it was run with once it is at its temperatures.
res = gbd.size.withRunning(res, progress);
seen = gbd.mat.review(res, seen, progress);
tf = all(strcmp(grades(chosen(res, seen)), grades(res.materials)));
end

function sel = chosen(res, seen)
% The materials the app would take now that a design has shown its parts.
S = res.params;
S.mat_seen = seen;
sel = gbd.mat.choose(S);
end

function tf = sameSearch(res, seen)
% Whether the materials the app would take now give the search the same numbers as those of the design, and the
% parts whose grade its steps name stay (gbd.arch.entries.materialSource).
now = gbd.arch.baseInputs(gbd.mat.keep(res.params, res));
S = res.params;
S.mat_seen = seen;
next = gbd.arch.baseInputs(S);
tf = isequaln(gbd.arch.select.numbers(now), gbd.arch.select.numbers(next)) && all(cellfun(@(kind) ...
    strcmp(gbd.mat.of(now, kind), gbd.mat.of(next, kind)), {'ring', 'shaft', 'housing'}));
end

function g = grades(sel)
g = structfun(@(s) {s.grade}, sel);
end

function res = withMaterials(res, seen)
% The design with its materials as it shows them (seen).
res.materials = renewed(res.materials, chosen(res, seen));
res.R.sized.materials = seen;
end

function res = asWritten(res, w, progress)
% The settled design res that w describes, with the reasons the settling had found.
if ~isfield(res, 'R') || isempty(gbd.arch.parts(res).arch)
    return
end
for f = reshape(fieldnames(w.told), 1, [])
    res.R.sized.(f{1}) = w.told.(f{1});
end
res.R.sized.least = w.least;
if isfield(w, 'search')
    res.R.sized.search = w.search;
end
if isfield(res, 'materials') && ~isempty(fieldnames(res.materials))
    res = withMaterials(res, gbd.mat.review(res, [], progress));
end
res = gbd.size.withRunning(res);            % nothing is calculated again: its step says why
res.candidates = withShown(res);
end

function old = renewed(old, new)
% The materials of the design with their masses, temperatures and findings. One the app would exchange, but
% could not, stays and has ok = false.
for f = reshape(fieldnames(old), 1, [])
    [a, b] = deal(old.(f{1}), new.(f{1}));
    if strcmp(a.grade, b.grade)
        old.(f{1}) = b;
        continue
    end
    k = strcmp({b.others.grade}, a.grade);
    [a.checks, a.ok, a.kg, a.figure] = deal(b.others(k).checks, b.others(k).ok, b.others(k).kg, b.others(k).figure);
    if ~a.ok
        bad = a.checks(~[a.checks.pass]);
        t = gbd.calc.shared.say('materials_reason_stays', {strjoin({bad.text_tr}, '. '), strjoin({bad.text_en}, '. ')});
        [a.reason_tr, a.reason_en] = deal([a.reason_tr ' ' t{1}], [a.reason_en ' ' t{2}]);
    end
    old.(f{1}) = a;
end
end

function [r, least, anew] = again(res, least, same, opts, progress)
% The design run again with the needs least and these options of gbd.run, with its goal and the sources of its
% inputs. It keeps its teeth. Only when it does not stand any more, its arrangement is searched again with
% the needs of its planet bearings and its span: anew is true, and least holds these needs. same tells that
% a search gets the same numbers from its materials as the one that found res.
anew = false;
if ~isempty(res.choice)
    if same
        opts = [{'LeastBore', least, 'Known', res.candidates}, opts];
    end
    r = toldRun(res.params, [{'Choice', res.choice}, opts], progress);
elseif keepsSearch(res)
    [~, choice] = nameOf(res);
    keep = struct('arch', res.arch, 'choice', choice, 'candidates', res.candidates, 'same', same);
    r = toldRun(res.params, [{'Keep', keep, 'LeastBore', least}, opts], progress);
    if ~r.ok
        keep.choice = [];
        needs = rmfield(least, intersect({'inp', 'mid', 'inter', 'prop'}, fieldnames(least)));
        r = toldRun(res.params, [{'Keep', keep, 'LeastBore', needs}, opts], progress);
        if r.ok
            [least, anew] = deal(needs, true);
        end
    end
elseif same                                 % 9310 or P53, say: the search would find the same again
    r = toldRun(res.params, [{'LeastBore', least, 'Known', res.candidates}, opts], progress);
else
    [r, anew] = deal(toldRun(res.params, opts, progress), true);
    least = struct('arch', r.arch);
end
if r.ok
    for f = intersect({'sources', 'revision', 'goal', 'stale', 'mode'}, fieldnames(res))'
        r.(f{1}) = res.(f{1});
    end
    if ~isempty(res.choice)
        r = inPlaceOf(r, res);              % the run of one design does not search the other arrangements
    end
end
end

function tf = keepsSearch(res)
% Whether the rounds keep the search that found the design: it tried every face width, and no complete
% proof is asked for, which compares every design with the final materials.
tf = isfield(res.R.in, 'variants') ...
    && ~(isfield(res.params, 'goal_proof') && strcmp(char(res.params.goal_proof), 'complete'));
end

function least = planetNeeds(res, least, planets)
% least with the clearance and the temperatures of the planet bearings, where one does not last.
p = gbd.size.warmPlanets(res, planets);
if ~isempty(p)
    least.planets = p;
end
end

function C = whatChanged(a, b)
% The stages a whose bearing did not last and that got other teeth, with what they are now in b.
C = struct('name', {}, 'from', {}, 'to', {}, 'life', {});
for k = 1:min(numel(a), numel(b))
    if a(k).life(1) < a(k).life(2) && ~isequal(a(k).teeth, b(k).teeth)
        C(end + 1) = struct('name', {a(k).name}, 'from', a(k).teeth, 'to', b(k).teeth, ...
            'life', [a(k).life(1), b(k).life(1), a(k).life(2)]); %#ok<AGROW>
    end
end
end

function least = leastSpan(res, least)
% least with the distance [mm] between the two bearings of the propeller shaft, and the one before,
% where the chosen bearings do not fit into it: the model then moves them apart by more than the
% shaft calculation may leave out (layout_span_tol). A distance the user gave stays as it is.
if ~isnan(res.params.span_prop_mm)
    return
end
P = gbd.cad.partPlan(res, struct('sweep', false, 'bearings', rmfield(gbd.maint.bearings(res), 'own')));
s = P.layout.spans(strcmp({P.layout.spans.shaft}, 'prop_shaft'));
if s.rel > gbd.cad.rule('layout_span_tol')
    before = s.design_mm;
    if isfield(least, 'span')
        before = least.span(2);
    end
    least.span = [5 * ceil(s.cad_mm / 5), before];
end
end

function least = leastSump(res, least, open)
% least with how much wider [mm] the housing must be than its gears ask for, so that the oil runs off
% under them (gbd.cad.oil.sumpRoom). The same where it runs off already, where no such growth helps,
% and unless open.
if ~open
    return
end
from = 0;
if isfield(least, 'sump')
    from = least.sump;
end
mm = gbd.cad.oil.sumpRoom(res, from);
if mm > from
    least.sump = mm;
end
end

function least = leastBores(res, least)
% least with the bore [mm] each shaft needs whose bearings do not last while running, the longest
% life [h] at its own bore and the life asked for; or whose warm inner ring is loose with every fit,
% what then holds it [µm, negative] and 0. The larger bore of the two counts. A ring that is loose
% only with the worst coefficients of the heat gets no larger bore: whether it is loose is not
% certain, and a larger bearing makes more heat (CT7-9: 65 mm for 50 mm, 2.4 kg more, and looser).
if ~isfield(res.R.sized, 'running') || isempty(res.R.sized.running)
    return
end
P = gbd.arch.parts(res);
B = gbd.calc.bearing.designSets(res);
in = res.R.in;
lim = gbd.size.limits();
accuracy = gbd.arch.brgRun(res.params).accuracy;
running = res.R.sized.running;
for s = P.shafts
    for x = running(startsWith({running.key}, [s.key '_']) & ~cellfun(@isempty, {running.class}))
        if isempty(x.seat) || ~(x.mid <= 0)
            continue
        end
        now = gbd.calc.fits.interference(s.d_o, 'bore', x.seat, accuracy);
        for d = s.d_o + in.shaft_step:in.shaft_step:min(s.d_o + lim.more, in.shaft_d_max)
            next = gbd.calc.fits.interference(d, 'bore', x.seat, accuracy);
            % the heat takes away as much per mm of bore as at the bore it has now
            t = gbd.size.seatOf(d, x.seat, next(1) - (now(1) - [x.hold(2), x.mid]) * d / s.d_o, accuracy);
            if t.hold(2) > 0
                if ~isfield(least, s.key) || least.(s.key)(1) < d
                    least.(s.key) = [d, x.mid, 0];
                end
                break
            end
        end
    end
    for b = B(startsWith({P.bearings.key}, [s.key '_']))
        v = b.values;
        [d, ~, life] = gbd.size.leastBore(v, s.d_o, in);
        if d > s.d_o && (~isfield(least, s.key) || least.(s.key)(1) < d)     % NaN: no bore has one
            least.(s.key) = [d, life, v.L10req_h];
        end
    end
end
end
