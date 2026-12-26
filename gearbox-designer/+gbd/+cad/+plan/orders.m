function [parts, F] = orders(parts, res)
%ORDERS Which of the selected bearings of a plan are not on a maker's shelf.
%   [parts, F] = gbd.cad.plan.orders(parts, res): parts those of the plan, res the gbd.run
%   result of the design, whose speeds judge them (gbd.calc.bearing.speed). In a selected
%   bearing that turns faster than its catalogue allows, bearing.order is the cage it needs
%   as an aircraft bearing ('brass', 'bronze', 'steel'); it is '' for a standard bearing and
%   without a selection. F has the findings
%     brg_order   aircraft bearings to order from the maker who publishes them
%     brg_ask     catalogue sizes no maker's page confirms for the speed: to be asked for
%     brg_fast    bearings too fast for every cage or for the DN limit of the design
%   each once, with the names of its bearings.
%   Every bearing gets the field bearing.wants, what the life of the design counts on and the
%   order therefore says: accuracy (the class of ISO 492) and of a bearing on a shaft clearance
%   (the group of ISO 5753-1), steel ('normal', 'S1' or 'M50', gbd.size.steelOf), of the rollers of a planet play_um (their smallest and largest
%   clearance [µm]), D_w (their diameter [mm]) and cut_um (how much smaller their radius is 1 mm
%   before the end [µm]).

F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
A = gbd.arch.parts(res);
all = A.bearings;
parts = gbd.cad.plan.bearingWants(parts, res);
names = struct('order', {cell(0, 2)}, 'ask', {cell(0, 2)}, 'fast', {cell(0, 2)});
for k = find(startsWith({parts.id}, 'brg_'))
    b = parts(k).bearing;
    if ~strcmp(b.source, 'catalog')
        continue
    end
    shaft = strrep(regexp(b.position, '^[a-z]+', 'match', 'once'), 'pinion', 'inp');
    at = find(startsWith({all.key}, [shaft '_']), 1);
    row = gbd.calc.bearing.rowOf(b.designation);
    if isempty(at) || isempty(row)
        continue
    end
    s = gbd.calc.bearing.speed(char(row.type), b.d, all(at).n * all(at).in.overspeed, row.n_lim, ...
        all(at).in.DN_max);
    kind = 'fast';
    if strcmp(s.state, 'standard')
        continue
    elseif strcmp(s.state, 'order')
        parts(k).bearing.order = s.cage;
        kind = 'ask';
        if isnan(row.mass)                  % from the table of aircraft bearings
            kind = 'order';
        end
    end
    names.(kind)(end + 1, :) = {parts(k).name_tr, parts(k).name_en};
end
for kind = reshape(fieldnames(names), 1, [])
    list = names.(kind{1});
    if ~isempty(list)
        F(end + 1) = gbd.cad.plan.finding(['brg_' kind{1}], {strjoin(list(:, 1), ', '), strjoin(list(:, 2), ', ')}); %#ok<AGROW>
    end
end
end
