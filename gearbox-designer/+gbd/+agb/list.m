function [acc, W] = list(t, res, opt)
%LIST The accessories of a design, ready for the accessory gearbox, and what is wrong with them.
%   [acc, W] = gbd.agb.list(t, res)
%   [acc, W] = gbd.agb.list(t, res, opt)
%
%   t is the accessory table of the page (gbd.agb.defaults, rows of gbd.agb.fromPad added),
%   res a result of gbd.run or []: its engine, its speeds and, for an oil pump without a
%   torque, its heat. opt.tol_pct is the width of a speed window on either side [%], rule
%   speed_tol by default.
%
%   acc is a 1xN struct array, one element per row of t, with
%     id, kind, name_tr, name_en, vital     name and kind; vital: the gearbox or the propeller
%                       is lost without it
%     on                'rgb', or 'engine' for the gearbox of the engine itself
%     n_lo, n_hi        speed window [rpm]
%     T, T_over, T_static     continuous, short overload and static torque [N·m]
%     P                 power [W] when the torque follows from it: T = P/omega in the middle
%                       of the window, to be taken again at the speed that is chosen; else NaN
%     M_over            overhung moment on the pad [N·m]
%     rotation, side    'cw', 'ccw', 'any' facing the pad; 'rear', 'front', 'any'
%     pad, D, L, m, cg  standard pad; diameter, length [mm]; mass [kg]; centre of gravity [mm]
%     J                 inertia of what turns in it [kg·m²]
%     origin            where each value comes from, a field per value (n, T, T_over, T_static,
%                       P, M_over, rotation, side, pad, D, L, m, cg, J): 'published', 'study' (the
%                       T700 example), 'standard' (the limit of its pad), 'user', 'calculated'
%                       (the lubrication calculator) or 'none'
%     active            it enters the gear train: used, geared, speed and torque known
%     why_tr, why_en    why not, '' for an active one
%     missing           cellstr of the values nobody gave: n, T, M_over, pad, D, L
%
%   A value of t goes first; it is 'user' when it differs from the row it started from. The
%   speed window is the range of t, else its ratio times the speed of ref, else the range of
%   its pad; a single speed gets the tolerance. The torque is that of t, else from its power
%   P, else for an oil or scavenge pump from the lubrication calculator, else the rating of
%   its pad. Supply and scavenge power go to one pump unless the list has scavenge pumps of
%   its own, which share theirs. The overhung moment is that of t, else m g cg, else the limit
%   of the pad. Nothing else is filled in: a value nobody gave is NaN and named.
%
%   W is a list of gbd.calc.warn, field the id of the accessory or '' for the whole list.
%   No input of the user stops the function.

G = 9.80665;                               % m/s^2
if nargin < 2
    res = [];
end
R = gbd.agb.data('rules');
tol = R.value(R.id == "speed_tol");
if nargin > 2 && isfield(opt, 'tol_pct') && ~isempty(opt.tol_pct)
    tol = opt.tol_pct;
end
K = gbd.agb.data('kinds');
PADS = gbd.agb.pads();
[engine, speed] = designOf(res);
E = gbd.agb.engineList(engine);
W = gbd.calc.warn();
t = named(t);
ids = matlab.lang.makeUniqueStrings(matlab.lang.makeValidName(cellstr(t.id)));
geared = t.use & t.on == "rgb" & ~ismember(t.kind, K.kind(K.drive == "electric"));
nScavenge = sum(geared & t.kind == "scavenge_pump");
pump = [];                                 % the pump powers of the design, once
acc = emptyAccessory();
for k = 1:height(t)
    acc(k) = accessory(k);
end
acc = reshape(acc, 1, []);
checkList();

    function a = accessory(k)
        % Row k of the table as an accessory, with the warnings on it.
        a = emptyAccessory();
        a(1).id = ids{k};
        a.kind = char(t.kind(k));
        a.name_tr = char(t.name_tr(k));
        a.name_en = char(t.name_en(k));
        a.on = char(t.on(k));
        kind = find(K.kind == t.kind(k), 1);
        a.vital = ~isempty(kind) && K.vital(kind) == 1;
        a.rotation = char(t.rotation(k));
        a.side = char(t.side(k));
        a.pad = char(t.pad(k));
        [a.n_lo, a.n_hi, a.P] = deal(NaN);
        used = t.use(k) && strcmp(a.on, 'rgb');
        [b, from] = baseOf(t.base(k), t.kind(k));

        % the numbers of the row: zero, negative and infinite ones are no values
        x = struct();
        for f = {'ratio', 'n_lo', 'n_hi', 'P', 'T', 'T_over', 'T_static', 'M_over', 'D', 'L', 'm', 'cg', 'J'}
            v = t.(f{1})(k);
            if ~isnan(v) && ~(v > 0 && isfinite(v))
                add(used, 'agb_bad_value', a, 'warning', say('agblist_bad_value_msg', nameOf(a), ...
                    say(['agblist_f_' f{1}])), say('agblist_bad_value_action'));
                v = NaN;
            end
            x.(f{1}) = v;
            o.(f{1}) = originOf(v, b, f{1}, from);
        end
        for f = {'rotation', 'side', 'pad'}
            o.(f{1}) = originOf(t.(f{1})(k), b, f{1}, from);
        end
        p = [];
        if ~isempty(a.pad)
            if any(PADS.id == a.pad)
                p = gbd.agb.pads(a.pad);
            else
                add(used, 'agb_unknown_pad', a, 'warning', say('agblist_unknown_pad_msg', nameOf(a), a.pad), ...
                    say('agblist_unknown_pad_action'));
                a.pad = '';
                o.pad = 'none';
            end
        end
        rating = struct('n_lo', NaN, 'n_hi', NaN, 'T', NaN, 'T_static', NaN, 'M_over', NaN);
        if ~isempty(p)
            rating = padValues(p);
        end

        % the speed window
        noEngine = false;
        o.n = 'none';
        if x.n_lo > x.n_hi
            add(used, 'agb_bad_range', a, 'warning', say('agblist_bad_range_msg', nameOf(a), x.n_lo, x.n_hi), ...
                say('agblist_bad_range_action'));
        elseif ~isnan(x.n_lo) || ~isnan(x.n_hi)
            [a.n_lo, a.n_hi] = window(min(x.n_lo, x.n_hi), max(x.n_lo, x.n_hi));
            o.n = o.n_lo;
            if strcmp(o.n_hi, 'user') || strcmp(o.n, 'none')
                o.n = o.n_hi;
            end
        elseif ~isnan(x.ratio) && ~isnan(speed.(char(t.ref(k))))
            at = x.ratio * speed.(char(t.ref(k)));
            [a.n_lo, a.n_hi] = window(at, at);
            o.n = o.ratio;
        elseif ~isnan(x.ratio)
            noEngine = true;
        elseif ~isnan(rating.n_lo)
            [a.n_lo, a.n_hi] = window(rating.n_lo, rating.n_hi);
            o.n = 'standard';
        end
        n = (a.n_lo + a.n_hi) / 2;
        omega = n * pi / 30;

        % torque
        a.T = x.T;
        if isnan(a.T) && ~isnan(x.P)
            a.P = x.P;
            o.T = o.P;
        elseif isnan(a.T) && used && ~isnan(omega) && any(strcmp(a.kind, {'oil_pump', 'scavenge_pump'}))
            a.P = pumpOf(a.kind);
            if ~isnan(a.P)
                o.P = 'calculated';
                o.T = 'calculated';
                add(used, 'agb_pump_power', a, 'info', say('agblist_pump_power_msg', nameOf(a), q(a.P / 1000), ...
                    q(n), q(a.P / omega)), say('agblist_pump_power_action'));
            end
        end
        if ~isnan(a.P)
            a.T = a.P / omega;
        elseif isnan(a.T) && ~isnan(rating.T)
            a.T = rating.T;
            if ~isnan(p.P_kW) && ~isnan(omega)
                a.T = p.P_kW * 1000 / omega;
            end
            o.T = 'standard';
        end
        if isnan(a.T)
            o.T = 'none';
        end
        a.T_over = x.T_over;
        a.T_static = x.T_static;
        if isnan(a.T_static) && ~isnan(rating.T_static)
            a.T_static = rating.T_static;
            o.T_static = 'standard';
        end

        % overhung moment, size, mass
        for f = {'D', 'L', 'm', 'cg', 'J'}
            a.(f{1}) = x.(f{1});
        end
        a.M_over = x.M_over;
        if isnan(a.M_over) && ~isnan(a.m * a.cg)
            a.M_over = a.m * G * a.cg / 1000;
            o.M_over = o.cg;
        elseif isnan(a.M_over) && ~isnan(rating.M_over)
            a.M_over = rating.M_over;
            o.M_over = 'standard';
        end
        a.origin = rmfield(o, {'ratio', 'n_lo', 'n_hi'});
        gone = [isnan([n, a.T, a.M_over]), isempty(a.pad), isnan([a.D, a.L])];
        fields = {'n', 'T', 'M_over', 'pad', 'D', 'L'};
        a.missing = fields(gone);
        a.active = geared(k) && ~isempty(kind) && ~isnan(n) && ~isnan(a.T);
        why = {'', ''};
        if strcmp(a.on, 'engine')
            why = say('agblist_why_engine');
        elseif ~t.use(k)
            why = say('agblist_why_off');
        elseif isempty(kind)
            why = say('agblist_why_kind');
        elseif ~geared(k)
            why = say('agblist_why_electric');
        elseif ~a.active
            why = say('agblist_why_data');
        end
        a.why_tr = why{1};
        a.why_en = why{2};

        if isempty(kind)
            add(used, 'agb_unknown_kind', a, 'warning', say('agblist_unknown_kind_msg', nameOf(a)), ...
                say('agblist_unknown_kind_action'));
        elseif used && ~geared(k)
            add(true, 'agb_electric', a, 'info', say('agblist_electric_msg', nameOf(a)), say('agblist_electric_action'));
        elseif geared(k)
            if noEngine
                add(true, 'agb_no_engine_speed', a, 'warning', say('agblist_no_engine_speed_msg', nameOf(a)), ...
                    say('agblist_no_engine_speed_action'));
            elseif isnan(n) && isnan(a.T)
                add(true, 'agb_no_data', a, 'warning', say('agblist_no_data_msg', nameOf(a)), say('agblist_no_data_action'));
            elseif isnan(n)
                add(true, 'agb_no_speed', a, 'warning', say('agblist_no_speed_msg', nameOf(a)), say('agblist_no_speed_action'));
            elseif isnan(a.T)
                add(true, 'agb_no_torque', a, 'warning', say('agblist_no_torque_msg', nameOf(a)), say('agblist_no_torque_action'));
            end
            checkPad(a, p, omega);
            if ~isempty(p) && any(strcmp(p.status, {'inactive', 'cancelled'})) && any(strcmp(a.origin.pad, {'user', 'standard'}))
                add(true, 'agb_old_pad', a, 'info', say('agblist_old_pad_msg', nameOf(a), p.id), say('agblist_old_pad_action'));
            end
        end
    end

    function checkPad(a, p, omega)
        % What the accessory asks of its pad against the limits of the standard.
        if isempty(p)
            return
        end
        if isnan(p.T_Nm) && isnan(p.P_kW)
            add(true, 'agb_pad_unrated', a, 'info', say('agblist_pad_unrated_msg', nameOf(a), p.id), ...
                say('agblist_pad_unrated_action'));
        elseif above(a.T, p.T_Nm)
            over('torque', a, p, a.T, p.T_Nm);
        elseif above(a.T * omega / 1000, p.P_kW)
            over('power', a, p, a.T * omega / 1000, p.P_kW);
        end
        if above(a.M_over, p.M_over_Nm)
            over('moment', a, p, a.M_over, p.M_over_Nm);
        end
        if above(a.m, p.m_max_kg)
            over('mass', a, p, a.m, p.m_max_kg);
        end
    end

    function over(what, a, p, value, limit)
        [v, l] = twoNumbers(value, limit);
        add(true, ['agb_over_pad_' what], a, 'warning', say(['agblist_over_' what '_msg'], nameOf(a), v, p.id, l), ...
            suggestion(a));
    end

    function s = suggestion(a)
        id = smallestPad(PADS, a);
        s = say('agblist_no_pad_fits_action');
        if ~isempty(id)
            s = say('agblist_larger_pad_action', id);
        end
    end

    function P = pumpOf(kind)
        % The power of the oil pump or of one scavenge pump [W].
        if isempty(pump)
            pump = pumpPower(res);
        end
        P = pump.supply;
        if strcmp(kind, 'scavenge_pump')
            P = pump.scavenge / nScavenge;
        elseif nScavenge == 0
            P = pump.supply + pump.scavenge;
        end
    end

    function [lo, hi] = window(lo, hi)
        % A single speed gets the tolerance on either side.
        if lo == hi
            [lo, hi] = deal(lo * (1 - tol / 100), hi * (1 + tol / 100));
        end
    end

    function checkList()
        % What the list as a whole lacks.
        if height(t) == 0
            add(true, 'agb_empty', [], 'info', say('agblist_empty_msg'), say('agblist_empty_action'));
            return
        end
        use = acc(t.use & t.on == "rgb");
        kinds = {use.kind};
        from = extractBefore(t.base + "/", "/");
        other = t.use & from ~= "" & from ~= "pad" & from ~= engine;
        if ~isempty(engine) && any(other)
            add(true, 'agb_other_engine', [], 'warning', say('agblist_other_engine_msg', namesOf(acc(other))), ...
                say('agblist_other_engine_action'));
        end
        near = t.use & t.on == "rgb" & t.relation == "family" & ~other;
        if any(near)
            add(true, 'agb_family', [], 'info', say('agblist_family_msg', ...
                char(strjoin(unique(t.applies_to(near)), ', '))), say('agblist_family_action'));
        end
        if ~any(ismember(kinds, {'prop_governor', 'prop_control'}))
            add(true, 'agb_no_governor', [], 'warning', say('agblist_no_governor_msg'), say('agblist_no_governor_action'));
        end
        if ~any(strcmp(kinds, 'oil_pump'))
            if any(E.own.kind == "oil_pump")
                add(true, 'agb_engine_oil', [], 'info', say('agblist_engine_oil_msg'), say('agblist_engine_oil_action'));
            else
                add(true, 'agb_no_oil_pump', [], 'warning', say('agblist_no_oil_pump_msg'), say('agblist_no_oil_pump_action'));
            end
        end
        for a = use(ismember(kinds, {'starter', 'starter_generator'}))
            if E.free_turbine == 1
                add(true, 'agb_starter', a, 'warning', say('agblist_starter_msg', nameOf(a)), say('agblist_starter_action'));
            elseif isnan(E.free_turbine)
                add(true, 'agb_starter_check', a, 'info', say('agblist_starter_check_msg', nameOf(a)), ...
                    say('agblist_starter_check_action'));
            end
        end
        bare = use(cellfun(@isempty, {use.pad}) & [use.active]);
        if ~isempty(bare)
            fits = cell(1, 0);
            none = false;
            for a = bare
                id = smallestPad(PADS, a);
                if isempty(id)
                    none = true;
                else
                    fits{end + 1} = {[a.name_tr ': ' id], [a.name_en ': ' id]}; %#ok<AGROW>
                end
            end
            action = say('agblist_no_pad_fits_action');
            if ~isempty(fits)
                key = 'agblist_no_pad_action';
                if none
                    key = 'agblist_no_pad_some_action';
                end
                action = say(key, {strjoin(cellfun(@(c) c{1}, fits, 'UniformOutput', false), ', '), ...
                    strjoin(cellfun(@(c) c{2}, fits, 'UniformOutput', false), ', ')});
                if any(isnan([bare.M_over, bare.m]))
                    action = strcat(action, {' ', ' '}, say('agblist_not_checked'));
                end
            end
            add(true, 'agb_no_pad', [], 'info', say('agblist_no_pad_msg', namesOf(bare)), action);
        end
    end

    function add(on, code, a, severity, msg, action)
        % One more warning, on the accessory a ([] for the list).
        if on
            field = '';
            if ~isempty(a)
                field = a.id;
            end
            W(end + 1) = gbd.calc.warn(code, field, severity, msg, action);
        end
    end
end

function a = emptyAccessory()
a = struct('id', {}, 'kind', {}, 'name_tr', {}, 'name_en', {}, 'vital', {}, 'on', {}, 'n_lo', {}, 'n_hi', {}, ...
    'P', {}, 'T', {}, 'T_over', {}, 'T_static', {}, 'M_over', {}, 'rotation', {}, 'side', {}, 'pad', {}, ...
    'D', {}, 'L', {}, 'm', {}, 'cg', {}, 'J', {}, 'origin', {}, 'active', {}, 'missing', {}, 'why_tr', {}, 'why_en', {});
end

function [engine, speed] = designOf(res)
% The engine of a run and the speeds the ratios refer to [rpm], NaN for one that is not known.
engine = '';
speed = struct('power', NaN, 'prop', NaN, 'gas', NaN);
if isstruct(res) && isfield(res, 'params') && isstruct(res.params)
    if isfield(res.params, 'engine_id')
        engine = char(string(res.params.engine_id));
    end
    for f = {'power', 'n_out_rpm'; 'prop', 'n_prop_rpm'}.'
        if isfield(res.params, f{2}) && isscalar(res.params.(f{2})) && res.params.(f{2}) > 0
            speed.(f{1}) = double(res.params.(f{2}));
        end
    end
end
end

function [b, from] = baseOf(base, kind)
% The row an accessory started from and the origin of its values; [] for one of the user.
b = [];
from = 'user';
if ~contains(base, "/")
    return
end
part = extractBefore(base, "/");
id = extractAfter(base, "/");
if part == "pad"
    T = gbd.agb.pads();
    K = gbd.agb.data('kinds');
    if any(T.id == id) && any(K.kind == kind)
        b = gbd.agb.fromPad(id, kind);
        from = 'standard';
    end
else
    T = gbd.agb.data('accessories');
    k = find(T.engine == part & T.id == id, 1);
    if ~isempty(k)
        b = gbd.agb.defaults(part);
        b = b(b.base == base, :);
        from = char(T.origin(k));
    end
end
end

function o = originOf(v, b, f, from)
% 'none' for no value, the origin of the row it started from when it is still the same.
o = 'user';
if (isnumeric(v) && isnan(v)) || (isstring(v) && any(v == ["", "any"]))
    o = 'none';
elseif ~isempty(b) && isequal(v, b.(f))
    o = from;
end
end

function tf = above(value, limit)
% Above the limit by more than the rounding of the data; false when either is not known.
tf = value > limit * (1 + 1e-5);
end

function [v, l] = twoNumbers(value, limit)
% The value and its limit as texts of three significant digits, more when they would look alike.
for d = 3:6
    v = q(value, d);
    l = q(limit, d);
    if ~strcmp(v{1}, l{1})
        break
    end
end
end

function s = q(x, digits)
% A number as text in both languages.
if nargin < 2
    digits = 3;
end
s = {gbd.ui.fmt(x, 'tr', 'Significant', digits), gbd.ui.fmt(x, 'en', 'Significant', digits)};
end

function s = nameOf(a)
s = {a.name_tr, a.name_en};
end

function s = namesOf(a)
s = {strjoin({a.name_tr}, ', '), strjoin({a.name_en}, ', ')};
end

function s = say(varargin)
s = gbd.calc.shared.say(varargin{:});
end
