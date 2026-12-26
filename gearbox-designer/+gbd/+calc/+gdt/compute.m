function out = compute(in)
%COMPUTE The geometric tolerance calculator: the frame by its rules, the measured
%   deviation against the tolerance with its bonus, and the virtual size.
%   out = gbd.calc.gdt.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.gdt.spec.
%
%   The frame is gbd.calc.gdt.frame's, the numbers gbd.calc.gdt.evaluate's [mm].
%   Checks: size (d_min <= d <= d_max; none for a surface) and deviation (measured <=
%   allowed). A frame that breaks a rule gives a warning on the field of each broken rule
%   and leaves the deviation not evaluated; so does a needed input at fault. A measured
%   size outside its limits is a finding of its own and earns no bonus: the deviation is
%   then judged against the tolerance in the frame.
%   Warnings besides those of the inputs and of the frame: gdt_size_order (error, on
%   gdt_dmax_mm: the upper limit below the lower), gdt_size (on gdt_d_mm, with what
%   machining can still save), gdt_deviation (on gdt_dx_mm for position, else on
%   gdt_dev_mm), gdt_virtual (on gdt_t_mm: a virtual size not above 0, not given).
%   The headline is the measured deviation with the allowed one as its limit. The summary says
%   whether the part meets the tolerance. Drawings: the frame with the three texts of
%   its characteristic, and the tolerance zone. Texts: data/strings/gdt.csv.

say = @gbd.calc.shared.say;
S = gbd.calc.gdt.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end

% ---------------------------------------------------------------- the frame
frameIds = {'gdt_characteristic', 'gdt_t_mm', 'gdt_zone', 'gdt_modifier', 'gdt_feature'};
datumIds = {'gdt_datum1', 'gdt_datum2', 'gdt_datum3'};
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, frameIds);
frameOk = isempty(bad);
cells = {{}; {}};
wrong = {};                             % the fields that break a rule of the frame
if frameOk
    datums = cellfun(@(id) datumOf(in, id), datumIds, 'UniformOutput', false);
    C = gbd.calc.gdt.frame(char(in.gdt_characteristic), in.gdt_t_mm, char(in.gdt_zone), ...
        char(in.gdt_modifier), datums, ~strcmp(in.gdt_feature, 'surface'));
    cells = C.cells;
    field = struct('value', 'gdt_t_mm', 'zone', 'gdt_zone', 'modifier', 'gdt_modifier', 'isSize', 'gdt_feature');
    for e = C.errors
        if e.datum > 0
            id = datumIds{e.datum};
        else
            id = field.(e.field);
        end
        wrong{end + 1} = id; %#ok<AGROW>
        warnings(end + 1) = gbd.calc.warn(e.code, id, 'error', e.msg, e.action); %#ok<AGROW>
    end
end

% ---------------------------------------------------------------- the measured part
is = @(id, value) isfield(in, id) && any(strcmp(in.(id), value));
position = is('gdt_characteristic', 'position');
if ~position
    devIds = {'gdt_dev_mm'};
elseif is('gdt_zone', 'width')
    devIds = {'gdt_dx_mm'};
else
    devIds = {'gdt_dx_mm', 'gdt_dy_mm'};
end
sizeIds = {};
if ~is('gdt_feature', 'surface')
    sizeIds = {'gdt_dmin_mm', 'gdt_dmax_mm', 'gdt_d_mm'};
end
[w, more] = gbd.calc.shared.checkInputs(in, S, [sizeIds, devIds]);
warnings = [warnings, w];
bad = [bad, more];
[lo, hi] = deal(valueOf(in, 'gdt_dmin_mm', bad), valueOf(in, 'gdt_dmax_mm', bad));
if ~isempty(sizeIds) && hi < lo
    warnings(end + 1) = gbd.calc.warn('gdt_size_order', 'gdt_dmax_mm', 'error', ...
        say('gdt_size_order_msg', mm(hi), mm(lo)), say('gdt_size_order_action', mm(lo)));
    bad = [bad, {'gdt_dmax_mm'}];
    hi = NaN;
end
m = struct('dmin', lo, 'dmax', hi, 'd', valueOf(in, 'gdt_d_mm', bad), 'dx', valueOf(in, 'gdt_dx_mm', bad), ...
    'dy', valueOf(in, 'gdt_dy_mm', bad), 'dev', valueOf(in, 'gdt_dev_mm', bad));
sizeBad = intersect([sizeIds, {'gdt_feature'}], bad, 'stable');
if frameOk
    m.t = in.gdt_t_mm;
    [m.zone, m.modifier, m.feature] = deal(char(in.gdt_zone), char(in.gdt_modifier), char(in.gdt_feature));
    E = gbd.calc.gdt.evaluate(char(in.gdt_characteristic), m);
end

% ---------------------------------------------------------------- checks
checks = gbd.calc.check();
if ~isempty(sizeIds)
    if ~isempty(sizeBad)
        c = gbd.calc.check('size', say('gdt_check_size'), 'not_evaluated', NaN, NaN, 'mm', ...
            named('gdt_reason_inputs', sizeBad, label));
    else
        state = 'pass';
        limit = hi;
        if m.d < lo || m.d > hi
            state = 'finding';
            side = 'high';
            if m.d < lo
                [limit, side] = deal(lo, 'low');
            end
            warnings(end + 1) = gbd.calc.warn('gdt_size', 'gdt_d_mm', 'warning', ...
                say('gdt_size_msg', mm(m.d), mm(lo), mm(hi)), ...
                say(['gdt_size_' char(in.gdt_feature) '_' side], mm(lo), mm(hi)));
        end
        c = gbd.calc.check('size', say('gdt_check_size'), state, m.d, limit, 'mm', ...
            say('gdt_reason_size', mm(m.d), mm(lo), mm(hi)));
    end
    checks(end + 1) = c;
end

needed = [frameIds, devIds];
if ~is('gdt_modifier', 'none')
    needed = [needed, sizeIds];         % the bonus is taken from the size
end
fault = intersect(needed, bad, 'stable');
why = {};
if ~isempty(fault)
    why = named('gdt_reason_inputs', fault, label);
elseif ~isempty(wrong)
    why = named('gdt_reason_frame', unique(wrong, 'stable'), label);
end
if isempty(why)
    c = gbd.calc.shared.limitCheck('deviation', say('gdt_check_deviation'), E.deviation, E.allowed, 'mm', 'max', {});
    if strcmp(c.state, 'finding')
        action = say('gdt_deviation_action', down(E.allowed));
        if position
            action = say('gdt_deviation_action_offset', down(E.allowed / 2));
        end
        warnings(end + 1) = gbd.calc.warn('gdt_deviation', devIds{1}, 'warning', ...
            say('gdt_deviation_msg', gbd.calc.shared.short(E.deviation, E.allowed), mm(E.allowed)), action);
    end
else
    c = gbd.calc.check('deviation', say('gdt_check_deviation'), 'not_evaluated', NaN, NaN, 'mm', why);
end
checks(end + 1) = c;

% ---------------------------------------------------------------- rows
rows = gbd.calc.row();
virtual = NaN;
if frameOk && isempty(wrong)
    [keyence, basics, nist] = deal('Keyence, GD&T Fundamentals', 'GD&T Basics', 'NISTIR 4744 (1992), 2.1');
    [how, source] = deal('read', keyence);
    if position
        [how, source] = deal(m.zone, [basics ', True Position']);
    end
    rows = addRow(rows, 't', 't', m.t, say('gdt_m_t'), keyence);
    rows = addRow(rows, 'dev', '\delta', E.deviation, say(['gdt_m_dev_' how]), source);
    rows = addRow(rows, 'mms', 'd_{MM}', E.mms, say('gdt_m_mms'), nist);
    rows = addRow(rows, 'lms', 'd_{LM}', E.lms, say('gdt_m_lms'), nist);
    source = [basics ', Maximum Material Condition'];
    if strcmp(m.modifier, 'lmc')
        source = [basics ', Least Material Condition'];
    end
    how = m.modifier;
    if ~strcmp(how, 'none') && ~E.sizeOk
        how = 'size';
    end
    rows = addRow(rows, 'bonus', 't_B', E.bonus, say(['gdt_m_bonus_' how]), source);
    rows = addRow(rows, 'allowed', 't_{eff}', E.allowed, say('gdt_m_allowed'), source);
    if E.virtual > 0
        virtual = E.virtual;
        rows = addRow(rows, 'virtual', 'd_V', virtual, ...
            say(['gdt_m_virtual_' m.modifier '_' m.feature]), [basics ', Virtual Condition']);
    elseif ~isnan(E.virtual)            % the material limit less t: t must stay below it
        limit = E.mms;
        if strcmp(m.modifier, 'lmc')
            limit = E.lms;
        end
        warnings(end + 1) = gbd.calc.warn('gdt_virtual', 'gdt_t_mm', 'warning', say('gdt_virtual_msg'), ...
            say('gdt_virtual_action', mm(limit)));
    end
end

% ---------------------------------------------------------------- headline, summary, drawings
value = NaN;
limit = {};
if isempty(why)
    value = E.deviation;
    limit = {{'max', E.allowed}};
    word = 'good';
    if ~E.ok
        word = 'bad';
    elseif strcmp(checks(1).id, 'size') && strcmp(checks(1).state, 'finding')
        word = 'size';
    end
    s = say(['gdt_summary_' word], C.text, gbd.calc.shared.short(E.deviation, E.allowed), mm(E.allowed));
    if ~strcmp(m.modifier, 'none')
        t = say('gdt_summary_nobonus');
        if E.sizeOk
            t = say('gdt_summary_bonus', mm(m.t), mm(E.bonus));
        end
        s = strcat(s, {' '}, t);
        if ~isnan(virtual)
            s = strcat(s, {' '}, say('gdt_summary_virtual', mm(virtual)));
        end
    end
else
    s = say('gdt_summary_none', why);
end
out.headline = gbd.calc.shared.headline(say('gdt_headline'), value, 'mm', checks, limit{:});
out.summary_tr = s{1};
out.summary_en = s{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
if ~any(strcmp(bad, 'gdt_characteristic'))
    characteristic = char(in.gdt_characteristic);
    out.figures = {@(ax, lang) drawFrame(ax, lang, characteristic, cells)};
    if isempty(why)
        offset = [];
        if position
            offset = [m.dx, m.dy];
        end
        out.figures{2} = @(ax, lang) drawZone(ax, lang, characteristic, m.zone, m.t, E, offset);
    end
end
out.zero_load = false;
end

% ---------------------------------------------------------------- helpers

function x = valueOf(in, id, bad)
% The value of a number input; NaN when it is at fault or not a number (an input the
% choices do not use is not checked).
x = NaN;
if ~any(strcmp(bad, id)) && isfield(in, id) && isnumeric(in.(id)) && isscalar(in.(id)) && isreal(in.(id))
    x = double(in.(id));
end
end

function s = datumOf(in, id)
% The datum of a choice as the frame writes it: '' for none, 'A-B' for A_B; '?', which
% the frame refuses, for anything that is no text.
s = '?';
if isfield(in, id) && ((ischar(in.(id)) && isrow(in.(id))) || (isstring(in.(id)) && isscalar(in.(id)) && strlength(in.(id)) > 0))
    s = strrep(char(in.(id)), '_', '-');
    if strcmp(s, 'none')
        s = '';
    end
end
end

function t = named(key, ids, label)
% The text key {tr, en} with the labels of the inputs ids.
list = cell(1, 2);
for j = 1:2
    list{j} = strjoin(cellfun(@(id) label.(id){j}, ids, 'UniformOutput', false), ', ');
end
t = gbd.calc.shared.say(key, list);
end

function rows = addRow(rows, id, symbol, value, method, source)
% A result row [mm], kept only when its value is a number.
if isfinite(value)
    rows(end + 1) = gbd.calc.row(id, gbd.calc.shared.say(['gdt_row_' id]), symbol, value, 'mm', method, source);
end
end

function t = mm(x)
% A size [mm] in both languages to 0.1 micrometre or five digits: the five digits of
% other numbers would hide the micrometres of a large size.
n = max(5, 5 + floor(log10(max(abs(x), 1))));
t = {gbd.ui.fmt(x, 'tr', 'Significant', n), gbd.ui.fmt(x, 'en', 'Significant', n)};
end

function t = down(x)
% An advised upper bound [mm], three digits rounded down, in both languages.
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', 'down'), gbd.ui.fmt(x, 'en', 'Significant', 3, 'Round', 'down')};
end
