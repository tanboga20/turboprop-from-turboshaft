function [A, W, done] = lightestWay(W, finish, least, oiled, ahead)
%LIGHTESTWAY The lightest way found to hold the planets whose housing holds with the elements of the page.
%   [A, W, done] = gbd.calc.housingfea.lightestWay(W, finish, least, oiled, ahead)
%   W       struct array of the ways: hoped, the expected mass of all parts [kg]; may, whether a housing is expected to
%           hold, once sized whether one does; never, whether none can; least, kg, ok and dry are filled here
%   finish  B = finish(i) sizes way i with the elements of the page: ok and kg [kg]. [] when it was stopped before
%           anything held
%   least   least(i), what all parts of way i weigh with the thinnest castings [kg]
%   oiled   oiled(B), whether every mesh and bearing of the design B gets oil
%   ahead   C = ahead(list) sizes several ways next to each other: a cell with what finish gives for each, [] for one
%           that was stopped before anything held. Left out or [], one is sized after the other
%   done    a cell with what finish or ahead gave for each way that was judged, [] for the others
%
%   The most promising way comes first, but what longer elements let expect rules out none: they have hoped for 81 kg
%   where 64 kg were found (M601E, thin discs). A way is left only where no housing helps it, or where its parts with the
%   thinnest castings are no lighter than the best one found. The oil is asked for the winner only. Where a place
%   stays dry the next lightest way takes its turn, and the ways left before are sized against that one. A dry one is
%   taken where no other holds. Stopped by the reader (gbd:stopped), the search ends with the best one that holds, else
%   with that error.
%   With ahead the ways are judged in the same order and by the same rules, whichever ends first. So A and W are the
%   same as without it. A way that is sized ahead and then left does not appear in W. The first to be sized together
%   are those whose least mass is below what the most promising one is expected to weigh.

if nargin < 5
    ahead = [];
end
[done, early, begun, taken, A] = deal(cell(1, numel(W)), cell(1, numel(W)), false(1, numel(W)), 0, []);
stopped = false;
[W.dry] = deal(false);
[W.least] = deal(NaN);
for i = find(~[W.never])
    W(i).least = least(i);
end
[~, by] = sortrows([~[W.may].', [W.hoped].']);
try
    while true
        for i = by(:).'
            best = Inf;
            if ~isempty(A) && A.ok
                best = A.kg;
            end
            if W(i).never || ~isempty(done{i}) || W(i).least >= best || (stopped && ~begun(i))
                continue
            end
            B = sizedNow(i, min(best, W(i).hoped));
            stopped = stopped || isempty(B);
            if isempty(B)
                continue
            end
            [done{i}, W(i).kg, W(i).ok, W(i).may] = deal(B, B.kg, B.ok, B.ok);
            if isempty(A) || (B.ok && ~A.ok) || (B.ok == A.ok && B.kg < A.kg)
                [A, taken] = deal(B, i);
            end
        end
        if stopped
            error('gbd:stopped', 'The calculation was stopped.');
        elseif isempty(A) || ~A.ok || oiled(A)
            break
        end
        W(taken).dry = true;
        [A, taken] = lightest([W.ok] & ~[W.dry]);
    end
catch e
    if ~strcmp(e.identifier, 'gbd:stopped') || ~any([W.ok])
        rethrow(e)
    end
end
if isempty(A) || ~A.ok && any([W.ok])
    wet = [W.ok] & ~[W.dry];
    if ~any(wet)
        wet = [W.ok];
    end
    A = lightest(wet);
end

    function B = sizedNow(i, bar)
        % Way i, with those that will be asked for after it where several run at a time.
        if ~isempty(ahead) && ~begun(i)
            list = by(:).';
            list = [i, list(~begun(list) & ~[W(list).never] & [W(list).least] < bar & list ~= i)];
            begun(list) = true;
            early(list) = ahead(list);
        elseif isempty(ahead)
            early{i} = finish(i);
        end
        B = early{i};
    end

    function [B, i] = lightest(among)
        % The lightest of these ways, [] and 0 without one.
        [B, i] = deal([], 0);
        k = find(among);
        if ~isempty(k)
            [~, j] = min([W(k).kg]);
            i = k(j);
            B = done{i};
        end
    end
end
