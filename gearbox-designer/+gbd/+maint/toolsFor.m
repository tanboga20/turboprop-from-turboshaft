function T = toolsFor(jobs, W, B, P)
%TOOLSFOR The tools the maintenance of a design needs, with the size each must have.
%   T = gbd.maint.toolsFor(jobs, W, B, P)
%
%   jobs  gbd.maint.tasks; W gbd.maint.wear; B gbd.maint.torques; P the part plan
%   T is a struct array in the order of data/maintenance/tools.csv, the tools some job names:
%     id, name_tr, name_en, use_tr, use_en
%     size_tr, size_en   what size it must have for this design, '' where the design does not
%                        ask for one: the range of the torque wrench and the micrometers, the
%                        load of the hoist (the mass of the parts of the plan times 1.5), the
%                        heat of the bearing heater
%     jobs               cellstr of the ids of the jobs that use it
%     source_tr, source_en
%   The heat is that of the tightest ring (gbd.maint.ringHeat), never above 120 °C.

D = gbd.maint.data('tools');
used = arrayfun(@(t) {{t.tools.id}}, jobs);
T = struct('id', {}, 'name_tr', {}, 'name_en', {}, 'use_tr', {}, 'use_en', {}, 'size_tr', {}, 'size_en', {}, ...
    'jobs', {}, 'source_tr', {}, 'source_en', {});
for k = 1:height(D)
    d = D(k, :);
    id = char(d.id);
    on = cellfun(@(u) any(strcmp(u, id)), used);
    if ~any(on)
        continue
    end
    size = sizeOf(id, W, B, P);
    T(end + 1) = struct('id', id, 'name_tr', char(d.name_tr), 'name_en', char(d.name_en), 'use_tr', ...
        char(d.use_tr), 'use_en', char(d.use_en), 'size_tr', size{1}, 'size_en', size{2}, 'jobs', ...
        {{jobs(on).id}}, 'source_tr', char(d.source_tr), 'source_en', char(d.source_en)); %#ok<AGROW>
end
end

function s = sizeOf(id, W, B, P)
say = @gbd.calc.shared.say;
s = {'', ''};
switch id
    case 'torque_wrench'
        x = [B.torque_Nm];
        x = x(isfinite(x));
        if ~isempty(x)
            s = say('maintlimits_size_wrench', three(min(x)), three(max(x)));
            if min(x) == max(x)
                s = say('maintlimits_size_wrench_one', three(x(1)));
            end
        end
    case 'micrometer'
        shaft = W(strcmp({W.kind}, 'seat_shaft'));
        bore = W(ismember({W.kind}, {'seat_housing', 'pin_bore'}));
        if ~isempty(shaft) && ~isempty(bore)
            s = say('maintlimits_size_micrometer', floor(min([shaft.new_lo])), ceil(max([shaft.new_hi])), ...
                floor(min([bore.new_lo])), ceil(max([bore.new_hi])));
        end
    case 'dial_gauge'
        x = [W(strcmp({W.kind}, 'runout')).limit];
        if ~isempty(x)
            s = say('maintlimits_size_dial', min(x));
        end
    case 'gear_gauge'
        x = [W(strcmp({W.kind}, 'tooth')).new_hi];
        x = x(~isnan(x));                   % the tolerances of the engine may not be known
        if ~isempty(x)
            s = say('maintlimits_size_gauge', three(min(x)), three(max(x)));
        end
    case 'hoist'
        if ~isempty(P)
            s = say('maintlimits_size_hoist', ceil(P.mass.cad_kg), 10 * ceil(1.5 * P.mass.cad_kg / 10));
        end
    case 'puller'
        shaft = W(strcmp({W.kind}, 'seat_shaft'));
        if ~isempty(shaft)
            size = regexp({shaft.id}, '_(\d+)_(\w+)$', 'tokens', 'once');
            [T, k] = max(cellfun(@(c) gbd.maint.ringHeat(str2double(c{1}), c{2}), size));
            d = [shaft(k).new_lo, shaft(k).new_hi];
            if T <= 120
                s = say('maintlimits_size_heater', round(mean(d)), T);
            else
                s = say('maintlimits_size_heater_hot', round(mean(d)));
            end
        end
end
end

function t = three(x)
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3), gbd.ui.fmt(x, 'en', 'Significant', 3)};
end
