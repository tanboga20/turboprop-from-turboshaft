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
%   (the group of ISO 5753-1), of the rollers of a planet play_um (their smallest and largest
%   clearance [µm]), D_w (their diameter [mm]) and cut_um (how much smaller their radius is 1 mm
%   before the end [µm]).

F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
A = gbd.arch.parts(res);
all = A.bearings;
parts = wanted(parts, A, gbd.arch.brgRun(res.params), res);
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
function parts = wanted(parts, A, run, res)
% The field bearing.wants of every bearing.
for k = find(strcmp({parts.kind}, 'bearing'))
    w = struct('accuracy', run.accuracy, 'clearance', run.class, 'play_um', [], 'D_w', [], 'cut_um', []);
    own = gbd.size.runningOf(res, parts(k).id);
    if ~isempty(own)
        w.clearance = own.class;
    end
    if startsWith(parts(k).id, 'planet_rollers')
        w.clearance = '';
        for s = A.planetary                 % the stage with rollers of this size
            g = s.ref.brg;
            if isfield(g, 'slice') && abs(g.d_pin - parts(k).bearing.d) < 1e-6 && abs(g.D_or - parts(k).bearing.D) < 1e-6
                w.play_um = g.slice.play_um;
                if ~isempty(own)            % what its heat takes away (gbd.size.running)
                    w.play_um = w.play_um + own.S(2) - w.play_um(1);
                end
                w.D_w = g.D_w - w.play_um(1) / 2000;
                w.cut_um = 1000 * gbd.calc.bearing.endRelief(g.D_w, g.L_w, g.L_w / 2 - 1);
            end
        end
    end
    parts(k).bearing.wants = w;
end
end
