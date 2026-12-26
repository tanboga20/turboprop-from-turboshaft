function out = compute(in)
%COMPUTE The ISO fits calculator: the clearance or interference of a hole and a shaft, or
%   of a bearing ring on its seat, at 20 °C and in operation.
%   out = gbd.calc.fits.compute(in) follows the calculator contract (gbd.calc.validateOut)
%   for the inputs in of gbd.calc.fits.spec.
%
%   The mode 'iso' takes the hole and the shaft from their ISO 286 classes; 'inner' a
%   bearing bore (gbd.calc.fits.ring) on a shaft class; 'outer' a bearing's outside
%   diameter in a hole class. gbd.calc.fits.fit gives the clearances; a clearance is
%   positive, an interference negative.
%   Checks, all at the temperatures entered:
%     fit_kind     (iso) the fit is of the kind wanted
%     ring_tight   (a ring under a rotating load) the mean clearance is 0 or less: such a
%                  ring creeps on a loose seat. The mean of the two limits is judged, not
%                  the loosest pair: the classes the makers recommend (js6, M7) leave a
%                  loose pair too (assumption of the app). A loosest pair with play is
%                  told by fits_loosest_pair: a note where the recommended class leaves
%                  such a pair too, else a warning
%     ring_play    (a ring under a stationary load, which may be loose) the largest
%                  clearance is not above that of the loosest class the makers name, G7 in
%                  a housing and g6 on a shaft, at 20 °C (assumption of the app: JTEKT
%                  gives the classes, not a limit)
%   Warnings: fits_kind_missed, fits_ring_slack and fits_ring_play on the class to change,
%   with the deviation that is enough and a class of the list that has it. For a ring the
%   class named is the one the makers recommend when that one passes the check, so that no
%   message asks for a class another one rejects;
%   fits_kind_changes (info, the kind differs from that at 20 °C); fits_seat (info, the
%   makers recommend another class, gbd.calc.fits.seat, and it holds in operation);
%   fits_no_heavy_row and fits_no_seat (info, no row for a heavy load or none at all);
%   fits_ring_band (info, the ring's band lies below the zero line); fits_not_defined (a
%   class ISO 286 does not give at this size, checks not evaluated).
%   The headline is the largest clearance in operation [µm], the loosest pair. The summary
%   says what kind of fit it is, how much clearance or interference it has and whether that
%   suits what is wanted. A deviation of an advice is a round number on the safe side
%   (gbd.calc.shared.roundBound). Every text comes from data/strings/fits.csv.

S = gbd.calc.fits.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end

% ---------------------------------------------------------------- inputs of the mode
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, {'fits_mode'});
mode = 'iso';
if isempty(bad)
    mode = char(in.fits_mode);
end
isRing = ~strcmp(mode, 'iso');
seatField = 'shaft_class';          % the class the user changes
ids = {'D_mm', 'T_hole_C', 'T_shaft_C', 'alpha_hole', 'alpha_shaft'};
switch mode
    case 'iso'
        ids = [ids, {'hole_class', 'shaft_class', 'fit_wanted'}];
    case 'inner'
        ids = [ids, {'shaft_class', 'ring_class', 'ring_load', 'brg_kind', 'PC'}];
    case 'outer'
        ids = [ids, {'hole_class', 'ring_class', 'ring_load', 'brg_kind', 'PC'}];
        seatField = 'hole_class';
end
[w, more] = gbd.calc.shared.checkInputs(in, S, ids);
warnings = [warnings, w];
bad = [bad, more];

% ---------------------------------------------------------------- the fit
F = [];
why = inputReason(setdiff(bad, 'PC', 'stable'), label);
if isempty(why)
    D = in.D_mm;
    dT = struct('T_hole', in.T_hole_C, 'T_shaft', in.T_shaft_C, 'alpha_hole', in.alpha_hole, ...
        'alpha_shaft', in.alpha_shaft);
    [hole, shaft, why, w] = parts(in, mode, D);
    warnings = [warnings, w];
    if isempty(why)
        F = gbd.calc.fits.fit(D, hole, shaft, dT);
    end
end

% ---------------------------------------------------------------- the check of the mode
rec = [];           % the seat the makers recommend; its class passes the check: recHolds
recHolds = false;
if isRing && ~isempty(F)
    rec = recommended();
    recHolds = ~isempty(rec.class) && holds(rec.class);
end
if ~isRing
    [checks, w] = kindCheck();
elseif ~any(strcmp(bad, 'ring_load')) && strcmp(in.ring_load, 'stationary')
    [checks, w] = playCheck();
else
    [checks, w] = tightCheck();
end
warnings = [warnings, w];
if ~isempty(F)
    warnings = [warnings, notes()];
end

% ---------------------------------------------------------------- output
value = NaN;
if ~isempty(F)
    value = F.Pmax;
end
out.headline = gbd.calc.shared.headline(say('fits_headline'), value, 'µm', checks);
if isfinite(value)                                  % a sentence for the clearance and for the interference
    if value > 0
        line = say('fits_headline_loose', short(value));
    elseif value < 0
        line = say('fits_headline_tight', short(-value));
    else
        line = say('fits_headline_none');
    end
    [out.headline.line_tr, out.headline.line_en] = line{:};
end
if isempty(F)
    s = say('fits_summary_none', why);
else
    s = summaryOf();
end
out.summary_tr = s{1};
out.summary_en = s{2};
out.rows = resultRows();
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = false;
if ~isempty(F)
    z = struct('names', {partNames()}, 'hole', [F.EI F.ES], 'shaft', [F.ei F.es], ...
        'cold', [F.P20min F.P20max], 'hot', [F.Pmin F.Pmax], 'isHot', F.dP ~= 0);
    out.figures = {@(ax, lang) drawZones(ax, lang, z)};
end

    function t = summaryOf()
        % the kind of the fit with its amounts, each a positive number, and the verdict of
        % the check of the mode
        amounts = struct('clearance', [F.Pmin F.Pmax], 'interference', -[F.Pmax F.Pmin], ...
            'transition', [F.Pmax -F.Pmin]);
        a = amounts.(F.kind);
        verdict = {'', ''};
        c = checks(1);
        if ~strcmp(c.state, 'not_evaluated')
            args = {};
            if strcmp(c.id, 'fit_kind') && strcmp(c.state, 'finding')
                args = {say(['fits_kind_' char(in.fit_wanted)])};
            end
            verdict = say(['fits_verdict_' c.id '_' c.state], args{:});
        end
        t = strtrim(say(['fits_summary_' F.kind], jointName(), short(a(1)), short(a(2)), verdict));
    end

    function [c, w] = kindCheck()
        % the fit against the kind wanted
        w = gbd.calc.warn();
        text = say('fits_check_fit_kind');
        if isempty(F)
            c = gbd.calc.check('fit_kind', text, 'not_evaluated', NaN, 0, 'µm', why);
            return
        end
        wanted = char(in.fit_wanted);
        x = F.Pmax;             % the limit of the fit that decides
        if strcmp(wanted, 'clearance') || (strcmp(wanted, 'transition') && ~strcmp(F.kind, 'interference'))
            x = F.Pmin;
        end
        state = 'pass';
        if ~strcmp(F.kind, wanted)
            state = 'finding';
        end
        kinds = {say(['fits_kind_' F.kind]), say(['fits_kind_' wanted])};
        c = gbd.calc.check('fit_kind', text, state, x, 0, 'µm', say('fits_reason_kind', kinds{:}));
        if strcmp(state, 'pass')
            return
        end
        good = @(G) strcmp(G.kind, wanted);
        if strcmp(wanted, 'clearance') || (strcmp(wanted, 'transition') && strcmp(F.kind, 'interference'))
            if strcmp(wanted, 'clearance')
                action = act('fits_act_es_down', F.es + F.Pmin, 'down', good);
            else
                action = act('fits_act_ei_down', F.ei + F.Pmax, 'down', good);
            end
        elseif strcmp(wanted, 'interference')
            action = act('fits_act_ei_up', F.ei + F.Pmax, 'up', good);
        else
            action = act('fits_act_es_up', F.es + F.Pmin, 'up', good);
        end
        w = gbd.calc.warn('fits_kind_missed', 'shaft_class', 'warning', ...
            say('fits_kind_missed_msg', kinds{:}, short(F.Pmin, 0), short(F.Pmax, 0)), action);
    end

    function [c, w] = tightCheck()
        % a ring under a rotating load sits tight
        w = gbd.calc.warn();
        x = NaN;
        if ~isempty(F)
            x = (F.Pmax + F.Pmin) / 2;
        end
        c = gbd.calc.shared.limitCheck('ring_tight', say('fits_check_ring_tight'), x, 0, 'µm', 'max', why);
        if strcmp(c.state, 'finding')
            w = gbd.calc.warn('fits_ring_slack', seatField, 'warning', ...
                say('fits_ring_slack_msg', short(F.Pmin, 0), short(F.Pmax, 0)), tighter(0));
        elseif strcmp(c.state, 'pass') && F.Pmax > 0
            severity = 'info';
            if recHolds && strcmp(rec.class, char(in.(seatField)))
                action = say('fits_loosest_own_action', rec.class);
            elseif recHolds && seatFit(rec.class).Pmax >= F.Pmax
                action = say('fits_loosest_looser_action', rec.class);
            else
                severity = 'warning';
                action = tighter(0);
            end
            w = gbd.calc.warn('fits_loosest_pair', seatField, severity, ...
                say('fits_loosest_pair_msg', short(F.Pmax, 0)), action);
        end
    end

    function [c, w] = playCheck()
        % a ring under a stationary load has no more play than the loosest class named
        w = gbd.calc.warn();
        x = NaN;
        lim = NaN;
        if ~isempty(F)
            x = F.Pmax;
            lim = playLimit();
        end
        c = gbd.calc.shared.limitCheck('ring_play', say('fits_check_ring_play'), x, lim, 'µm', 'max', why);
        if strcmp(c.state, 'finding')
            w = gbd.calc.warn('fits_ring_play', seatField, 'warning', ...
                say('fits_ring_play_msg', short(F.Pmax, lim), short(lim), short(F.dP)), tighter(lim));
        end
    end

    function lim = playLimit()
        % the largest clearance of the ring in G7 or on g6 at 20 °C [µm]
        if strcmp(mode, 'outer')
            lim = gbd.calc.fits.fit(D, 'G7', shaft, []).Pmax;
        else
            lim = gbd.calc.fits.fit(D, hole, 'g6', []).Pmax;
        end
    end

    function t = tighter(target)
        % the action that makes the ring sit tighter: the recommended class where it passes
        % the check, else what brings the largest clearance down to target [µm]
        if recHolds
            t = say(['fits_act_seat_' strrep(seatField, '_class', '')], rec.class);
            return
        end
        good = @(G) G.Pmax <= target;
        if strcmp(seatField, 'hole_class')
            t = act('fits_act_ES_down', F.ES - (F.Pmax - target), 'down', good);
        else
            t = act('fits_act_ei_up', F.ei + (F.Pmax - target), 'up', good);
        end
    end

    function t = act(key, x, way, good)
        % the class of the list nearest to the present one for which good holds, then the
        % action key with the deviation x that is enough, as a round number on the safe side
        def = S.inputs(strcmp({S.inputs.id}, seatField));
        best = '';
        near = Inf;
        for k = 1:numel(def.choices)
            try
                if strcmp(seatField, 'hole_class')
                    G = gbd.calc.fits.fit(D, def.choices{k}, shaft, dT);
                else
                    G = gbd.calc.fits.fit(D, hole, def.choices{k}, dT);
                end
            catch err
                if ~startsWith(err.identifier, 'gbd:iso286:')
                    rethrow(err);
                end
                continue
            end
            far = abs(G.Pmax + G.Pmin - F.Pmax - F.Pmin);
            if good(G) && far < near
                best = def.choices{k};
                near = far;
            end
        end
        if isempty(best)
            first = say('fits_act_no_class');
        else
            first = say('fits_act_class', best);
        end
        t = strcat(first, {' '}, say(key, gbd.calc.shared.roundBound(x, way)));
    end

    function w = notes()
        % what the user should know beside the check
        w = gbd.calc.warn();
        cold = gbd.calc.fits.kindOf(F.P20max, F.P20min);
        if ~strcmp(cold, F.kind)
            w(end + 1) = gbd.calc.warn('fits_kind_changes', 'T_hole_C', 'info', ...
                say('fits_kind_changes_msg', say(['fits_kind_' cold]), say(['fits_kind_' F.kind]), short(F.dP)), ...
                say('fits_kind_changes_action'));
        end
        if ~isRing
            return
        end
        s = rec;
        if strcmp(mode, 'inner') && ~strcmp(s.class, char(in.(seatField))) && isTighter(char(in.(seatField)), s.class)
            w(end + 1) = gbd.calc.warn('fits_seat_tight', seatField, 'info', ...
                say('fits_seat_tight_msg', char(in.(seatField)), s.class), say('fits_seat_tight_action'));
        elseif recHolds && ~strcmp(s.class, char(in.(seatField)))
            w(end + 1) = gbd.calc.warn('fits_seat', seatField, 'info', ...
                say('fits_seat_msg', s.class, say(['fits_level_' s.level]), s.table_class), ...
                say('fits_seat_action', s.class));
        end
        if ~s.exact
            key = 'fits_no_heavy_row_msg';
            if ~recHolds
                key = 'fits_no_heavy_loose_msg';
            end
            w(end + 1) = gbd.calc.warn('fits_no_heavy_row', 'PC', 'info', ...
                say(key, D, s.class), say('fits_no_heavy_row_action'));
        end
        if isempty(s.class)
            w(end + 1) = gbd.calc.warn('fits_no_seat', seatField, 'info', ...
                say('fits_no_seat_msg', D), say('fits_no_seat_action'));
        end
        if strcmp(mode, 'inner')
            H = gbd.calc.fits.fit(D, 'H7', shaft, dT);
            w(end + 1) = gbd.calc.warn('fits_ring_band', 'ring_class', 'info', ...
                say('fits_ring_band_msg', short(F.EI), shaft, short(F.Pmin, 0), short(F.Pmax, 0), ...
                short(H.Pmin, 0), short(H.Pmax, 0)), ...
                say('fits_ring_band_action'));
        end
    end

    function s = recommended()
        % the seat of the makers' tables for the ring (gbd.calc.fits.seat)
        PC = NaN;
        if ~any(strcmp(bad, 'PC')) && isfield(in, 'PC') && ~isempty(in.PC)
            PC = in.PC;
        end
        side = 'bore';
        if strcmp(mode, 'outer')
            side = 'outside';
        end
        s = gbd.calc.fits.seat(side, D, char(in.ring_load), char(in.brg_kind), PC);
    end

    function tf = isTighter(cls, than)
        % whether the seat class cls of an inner ring has more interference than the class than
        I = gbd.calc.fits.interference(D, 'bore', cls, char(in.ring_class));
        J = gbd.calc.fits.interference(D, 'bore', than, char(in.ring_class));
        tf = I(1) > J(1);
    end

    function G = seatFit(cls)
        % the fit of the ring in the seat class cls in operation
        if strcmp(mode, 'outer')
            G = gbd.calc.fits.fit(D, cls, shaft, dT);
        else
            G = gbd.calc.fits.fit(D, hole, cls, dT);
        end
    end

    function tf = holds(cls)
        % whether the ring in the seat class cls passes the check of its load in operation
        G = seatFit(cls);
        if strcmp(in.ring_load, 'stationary')
            tf = G.Pmax <= playLimit();
        else
            tf = G.Pmax + G.Pmin <= 0;
        end
    end

    function rows = resultRows()
        rows = gbd.calc.row();
        if isempty(F)
            return
        end
        ISO = 'ISO 286-1:2010; ISO 286-2:2010';
        RING = 'JTEKT, Table 7-3; NTN, Table 4.3 (ISO 492)';
        h = {'fits_m_class', ISO};
        s = h;
        if strcmp(mode, 'inner')
            h = {'fits_m_ring', RING};
        elseif strcmp(mode, 'outer')
            s = {'fits_m_ring', RING};
        end
        add('ES', 'ES', F.ES, say(h{1}), h{2});
        add('EI', 'EI', F.EI, say(h{1}), h{2});
        add('es', 'es', F.es, say(s{1}), s{2});
        add('ei', 'ei', F.ei, say(s{1}), s{2});
        add('P20max', 'c_{max,20}', F.P20max, say('fits_m_P20max'), 'ISO 286-1:2010');
        add('P20min', 'c_{min,20}', F.P20min, say('fits_m_P20min'), 'ISO 286-1:2010');
        add('dP', '\Delta c_T', F.dP, say('fits_m_dP'), 'Wikipedia, ISO 1 (20 °C)');
        add('Pmax', 'c_{max}', F.Pmax, say('fits_m_Pmax'), 'ISO 286-1:2010');
        add('Pmin', 'c_{min}', F.Pmin, say('fits_m_Pmin'), 'ISO 286-1:2010');
        add('Pmean', 'c_m', (F.Pmax + F.Pmin) / 2, say('fits_m_Pmean'), 'ISO 286-1:2010');
        if strcmp(mode, 'inner')
            H = gbd.calc.fits.fit(D, 'H7', shaft, dT);
            add('PHmax', 'c_{max,H7}', H.Pmax, say('fits_m_PH'), ISO);
            add('PHmin', 'c_{min,H7}', H.Pmin, say('fits_m_PH'), ISO);
        end

        function add(id, symbol, x, method, source)
            rows(end + 1) = gbd.calc.row(id, say(['fits_row_' id]), symbol, x, 'µm', method, source);
        end
    end

    function n = partNames()
        % the names of the hole and the shaft of the drawing, {hole {tr, en}, shaft}
        n = {say('fits_name_hole', className(hole)), say('fits_name_shaft', className(shaft))};
        if strcmp(mode, 'inner')
            n{1} = say('fits_name_bore', in.ring_class);
        elseif strcmp(mode, 'outer')
            n{2} = say('fits_name_outside', in.ring_class);
        end
    end

    function n = jointName()
        switch mode
            case 'iso'
                n = say('fits_joint_iso', D, hole, shaft);
            case 'inner'
                n = say('fits_joint_inner', D, in.ring_class, shaft);
            case 'outer'
                n = say('fits_joint_outer', D, in.ring_class, hole);
        end
    end
end

% ---------------------------------------------------------------- helpers

function [hole, shaft, why, w] = parts(in, mode, D)
% The hole and the shaft of the mode, each a class or a ring's band [upper lower] (see
% gbd.calc.fits.fit); why, the reason {tr, en}, and the warnings when a class is not
% defined at D.
hole = '';
shaft = '';
if ~strcmp(mode, 'inner')
    hole = char(in.hole_class);
end
if ~strcmp(mode, 'outer')
    shaft = char(in.shaft_class);
end
why = {};
w = gbd.calc.warn();
for c = {hole, shaft; 'hole_class', 'shaft_class'}
    if isempty(c{1})
        continue
    end
    try
        gbd.std.iso286.limits(D, c{1});
    catch err
        if ~startsWith(err.identifier, 'gbd:iso286:')
            rethrow(err);
        end
        why = say('fits_reason_not_defined', c{1}, D);
        w(end + 1) = gbd.calc.warn('fits_not_defined', c{2}, 'warning', why, ...
            say('fits_not_defined_action', c{1})); %#ok<AGROW>
    end
end
if strcmp(mode, 'inner')
    r = gbd.calc.fits.ring(D, 'bore', in.ring_class);
    hole = [r.upper r.lower];
elseif strcmp(mode, 'outer')
    r = gbd.calc.fits.ring(D, 'outside', in.ring_class);
    shaft = [r.upper r.lower];
end
end

function t = short(varargin)
% A calculated value for a sentence (gbd.calc.shared.short).
t = gbd.calc.shared.short(varargin{:});
end

function s = className(part)
% The class of a part, '' for a ring.
s = '';
if ischar(part)
    s = part;
end
end

function why = inputReason(bad, label)
% The reason {tr, en} of a check that needs the inputs at fault, bad; {} when none is.
why = {};
if isempty(bad)
    return
end
tr = strjoin(cellfun(@(id) label.(id){1}, bad, 'UniformOutput', false), ', ');
en = strjoin(cellfun(@(id) label.(id){2}, bad, 'UniformOutput', false), ', ');
why = say('fits_reason_inputs', {tr, en});
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
