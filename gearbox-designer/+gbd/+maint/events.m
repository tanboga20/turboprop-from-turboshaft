function E = events(res, torsion)
%EVENTS What to do after an overtorque, an overspeed, a sudden stop and the like.
%   E = gbd.maint.events(res)
%   E = gbd.maint.events(res, torsion)
%
%   res a gbd.run result; torsion the result of the torsional dynamics tool for it
%   (gbd.calc.torsion.compute), [] or missing when the tool was not run. E is a struct array
%   in the order overtorque, overspeed, sudden_stop, prop_strike, oil_pressure, metal_found
%   (0x0 without a design), with the fields
%     id, title_tr, title_en, about_tr, about_en   its name and what it is
%     state     'evaluated'      its limits follow from the design
%               'not_evaluated'  a limit exists but is not known; the reason says why
%               'always'         it has no limit, the steps are due every time
%     reason_tr, reason_en   why there is no limit, '' for 'evaluated'
%     value, limit, unit     sudden stop: the torque of the stop in the propeller shaft and
%                            the torque at which the shaft yields [N·m]; NaN otherwise
%     zones     one per range, rising: lo, hi in unit ('%' of the rated torque or speed),
%               the same in lo_abs, hi_abs, abs_unit (N·m or rpm at the input shaft), do and
%               why in both languages. hi of the last one is Inf; NaN where the event has no
%               range
%     parts     overtorque and overspeed: the parts in the order they reach their limit: key,
%               label_tr, label_en, ratio (the limit over the rated torque or speed),
%               cause_tr, cause_en
%     examples  what other engines do (gbd.maint.interval)
%     source_tr, source_en
%
%   Overtorque: up to the transient factor K_over the design carries the torque; from there to
%   the static limit a crack may have started; above it a part has yielded. The static limit is
%   the lowest torque at which a static safety of the design is 1:
%     tooth root    K = K_over S_F,st          (the stress grows with the torque)
%     tooth flank   K = K_over S_H,st^2        (the stress grows with its root)
%     shaft         K = K_over n_yield         (every load of the shaft grows with the torque;
%                   on the propeller shaft, where the propeller's own loads do not, this is on
%                   the safe side)
%   with the safeties at K_over that the design stores. The carrier, its pins, the bearings
%   and the joints are not in it.
%   Overspeed: up to the overspeed factor the bearings were sized; the next limit is the
%   lowest critical speed of a shaft.

if nargin < 2
    torsion = [];
end
P = gbd.arch.parts(res);
E = struct('id', {}, 'title_tr', {}, 'title_en', {}, 'about_tr', {}, 'about_en', {}, 'state', {}, ...
    'reason_tr', {}, 'reason_en', {}, 'value', {}, 'limit', {}, 'unit', {}, 'zones', {}, 'parts', {}, ...
    'examples', {}, 'source_tr', {}, 'source_en', {});
if isempty(P.arch)
    return
end
in = res.R.in;
say = @gbd.calc.shared.say;
none = {'', ''};
plain = any(strcmp({P.planetary.bearing}, 'plain'));

% the torque: transient factor, then the first static limit
parts = staticLimits(P);
E(end + 1) = event('overtorque', 'evaluated', none, zonesOf('overtorque', in.K_over, parts, in.T_PT, 'N·m'), parts);

% the speed: overspeed factor, then the first critical speed
parts = part();
for x = P.shafts
    parts(end + 1) = part(x.key, {x.label_tr, x.label_en}, x.ref.n_cr / x.n, say('maint_cause_critical')); %#ok<AGROW>
end
parts = rising(parts);
E(end + 1) = event('overspeed', 'evaluated', none, zonesOf('overspeed', in.overspeed, parts, in.n_PT, 'rpm'), parts);

% the sudden stop: its torque is known from the torsion tool only
[state, reason, peak, yield] = stopTorque(torsion);
do = say('maint_do_stop');
why = say('maint_why_stop');
if strcmp(state, 'evaluated')
    if peak > yield
        do = strcat(do, {' '}, say('maint_do_stop_replace'));
        why = say('maint_why_stop_yields', round(peak), round(yield));
    else
        why = say('maint_why_stop_holds', round(peak), round(yield));
    end
end
e = event('sudden_stop', state, reason, zone(do, why), part());
[e.value, e.limit, e.unit] = deal(peak, yield, 'N·m');
E(end + 1) = e;

E(end + 1) = event('prop_strike', 'always', say('maint_always'), zone(say('maint_do_strike'), say('maint_why_strike')), part());

do = say('maint_do_oil');
why = say('maint_why_oil');
if plain
    do = strcat(do, {' '}, say('maint_do_oil_plain'));
    why = strcat(why, {' '}, say('maint_why_oil_plain'));
end
E(end + 1) = event('oil_pressure', 'not_evaluated', say('maint_oil_unknown'), zone(do, why), part());

why = say('maint_why_metal');
if plain
    why = strcat(why, {' '}, say('maint_why_metal_plain'));
else
    why = strcat(why, {' '}, say('maint_why_metal_cage'));
end
E(end + 1) = event('metal_found', 'always', say('maint_always'), zone(say('maint_do_metal'), why), part());
end

function e = event(id, state, reason, zones, parts)
% One event with its texts and examples.
say = @gbd.calc.shared.say;
title = say(['maint_event_' id]);
about = say(['maint_about_' id]);
key = 'maint_source_event';
if strcmp(state, 'evaluated')
    key = 'maint_source_limits';
end
source = say(key);
T = gbd.maint.data('published');
T = T(T.task == string(id), :);
S = table2struct(convertvars(removevars(T, {'task', 'applies', 'read_date'}), @isstring, 'cellstr'));
e = struct('id', id, 'title_tr', title{1}, 'title_en', title{2}, 'about_tr', about{1}, 'about_en', about{2}, ...
    'state', state, 'reason_tr', reason{1}, 'reason_en', reason{2}, 'value', NaN, 'limit', NaN, 'unit', '', ...
    'zones', zones, 'parts', parts, 'examples', reshape(S, 1, []), 'source_tr', source{1}, 'source_en', source{2});
end

function z = zonesOf(id, sized, parts, rated, unit)
% The three ranges of a torque or speed: sized for it, above that, above the limit of the
% first part.
say = @gbd.calc.shared.say;
first = max(parts(1).ratio, sized);
edge = [1, sized, first, Inf];
name = {parts(1).label_tr, parts(1).label_en};
cause = {parts(1).cause_tr, parts(1).cause_en};
z = zone();
for k = 1:3
    do = say(sprintf('maint_do_%s%d', id, k));
    if k < 3
        why = say(sprintf('maint_why_%s%d', id, k));
    else
        why = say(sprintf('maint_why_%s3', id), name, cause);
    end
    z(k) = zone(do, why, 100 * edge(k:k + 1), rated * edge(k:k + 1), unit);
end
end

function z = zone(do, why, range, absolute, unit)
% One range with its steps; without arguments the empty list.
if nargin == 0
    z = struct('lo', {}, 'hi', {}, 'unit', {}, 'lo_abs', {}, 'hi_abs', {}, 'abs_unit', {}, 'do_tr', {}, ...
        'do_en', {}, 'why_tr', {}, 'why_en', {});
    return
end
percent = '%';
if nargin < 3
    [range, absolute] = deal([NaN NaN]);
    [percent, unit] = deal('');
end
z = struct('lo', range(1), 'hi', range(2), 'unit', percent, 'lo_abs', absolute(1), 'hi_abs', absolute(2), ...
    'abs_unit', unit, 'do_tr', do{1}, 'do_en', do{2}, 'why_tr', why{1}, 'why_en', why{2});
end

function parts = staticLimits(P)
% The torque, over the rated one, at which each gear and shaft has a static safety of 1.
say = @gbd.calc.shared.say;
G = gearsOf(P);
parts = part();
for g = G
    m = P.meshes(g.mesh);
    r = m.ref.rs;
    [K, k] = min(m.K_st * [r.(sprintf('S_F%d', g.side)), r.(sprintf('S_H%d', g.side))^2]);
    causes = {'maint_cause_root', 'maint_cause_flank'};
    p = part(g.key, {g.label_tr, g.label_en}, K, say(causes{k}));
    old = strcmp({parts.key}, g.key);        % a planet: the lower limit of its two meshes
    if ~any(old)
        parts(end + 1) = p; %#ok<AGROW>
    elseif K < parts(old).ratio
        parts(old) = p;
    end
end
for x = P.shafts
    parts(end + 1) = part(x.key, {x.label_tr, x.label_en}, x.in.K_over * x.ref.sh.n_yield, say('maint_cause_yield')); %#ok<AGROW>
end
parts = rising(parts);
end

function p = part(key, label, ratio, cause)
% One part with its limit; without arguments the empty list.
if nargin == 0
    p = struct('key', {}, 'label_tr', {}, 'label_en', {}, 'ratio', {}, 'cause_tr', {}, 'cause_en', {});
    return
end
p = struct('key', key, 'label_tr', label{1}, 'label_en', label{2}, 'ratio', ratio, 'cause_tr', cause{1}, 'cause_en', cause{2});
end

function parts = rising(parts)
[~, k] = sort([parts.ratio]);
parts = parts(k);
end

function [state, reason, peak, yield] = stopTorque(torsion)
% The torque of a sudden stop and the torque the propeller shaft yields at, from the check
% stop_torque of the torsion tool.
say = @gbd.calc.shared.say;
[state, reason, peak, yield] = deal('not_evaluated', say('maint_stop_not_run'), NaN, NaN);
if ~isstruct(torsion) || ~isfield(torsion, 'checks')
    return
end
c = torsion.checks(strcmp({torsion.checks.id}, 'stop_torque'));
if ~isscalar(c)
    return
end
if strcmp(c.state, 'not_evaluated')
    reason = say('maint_stop_missing', {c.reason_tr, c.reason_en});
    return
end
[state, reason, peak, yield] = deal('evaluated', {'', ''}, c.value, c.limit);
end
