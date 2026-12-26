function out = compute(in)
%COMPUTE The heat treatment calculator: how deep the hard layer of a gear tooth must be.
%   out = gbd.calc.heat.compute(in) follows the calculator contract (gbd.calc.validateOut) for
%   the inputs in of gbd.calc.heat.spec. The headline is the least case depth to ask for, after
%   grinding [mm].
%   The depth, the time and the checks of the treatment chosen are those of
%   gbd.prod.caseDesign, which the production plan uses too. The rows show the windows of
%   carburizing and nitriding side by side (gbd.prod.caseWindow), and the summary says which of
%   them gives the depth the load asks for.
%   Every check that finds something has its warning on the field to change: the depth the user
%   entered, the treatment when only the other one reaches the depth, else the load, the tooth
%   tip or the hardness. An input that is missing or out of range leaves the checks not
%   evaluated and is named. Every text comes from data/strings/heat.csv.

S = gbd.calc.heat.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S);
if ~any(ismember({'dlo_mm', 'dhi_mm'}, bad)) && ~isempty(in.dlo_mm) && ~isempty(in.dhi_mm) && in.dlo_mm > in.dhi_mm
    warnings(end + 1) = gbd.calc.warn('heat_order', 'dlo_mm', 'warning', ...
        say('heat_order_msg', in.dlo_mm, in.dhi_mm), say('heat_order_action', in.dhi_mm));
    bad{end + 1} = 'dlo_mm';
end
for f = bad                                % nothing is computed from a bad value
    in.(f{1}) = NaN;
end
why = {};
if ~isempty(bad)
    names = @(j) strjoin(cellfun(@(id) label.(id){j}, bad, 'UniformOutput', false), ', ');
    why = say('heat_reason_inputs', {names(1), names(2)});
    if any(strcmp(bad, 'heat_process'))
        in.heat_process = 'carburize';
    end
    if any(strcmp(bad, 'heat_quality'))
        in.heat_quality = 'MQ';
    end
end

% ---------------------------------------------------------------- the hard layer
process = char(in.heat_process);
carb = strcmp(process, 'carburize');
q = struct('process', process, 'contact', 'tooth', 'quality', char(in.heat_quality), 'mn', in.mn_mm, ...
    'san', in.san_mm, 'p0', in.p0_MPa, 'R', in.R_mm, 'E', 1000 * in.E_GPa / (2 * (1 - 0.3^2)), 'k', in.k_need, ...
    'HV', in.surf_HV, 'core', in.core_HRC, 'depth_lo', in.dlo_mm, 'depth_hi', in.dhi_mm, ...
    'stock', in.stock_mm * carb, 'T_C', in.Tc_C, 'Cs', in.Cs_pct, 'C0', in.C0_pct, 'why', {why});
D = gbd.prod.caseDesign(q);
checks = D.checks;
[c_lo, c_hi, c_opt] = gbd.prod.caseWindow('carburize', in.mn_mm);
[n_lo, n_hi, ~, n_deep] = gbd.prod.caseWindow('nitride', in.mn_mm);
c_most = min(c_hi, 0.56 * in.san_mm);

% ---------------------------------------------------------------- warnings of the findings
for c = checks(strcmp({checks.state}, 'finding'))
    msg = {c.reason_tr, c.reason_en};
    switch c.id
        case 'depth_low'
            deeper('heat_thin', c.limit);
        case 'depth_high'
            shallower('heat_thick', c.limit);
        case 'depth_load'
            if D.need <= D.hi
                deeper('heat_load', D.need);
            elseif ~carb && D.need <= c_most
                give('heat_load', 'heat_process', say('heat_act_carburize', bound(c_most, 'down')));
            elseif carb && D.need <= n_deep
                give('heat_load', 'heat_process', say('heat_act_nitride', n_deep));
            else
                give('heat_load', 'p0_MPa', say('heat_act_load', bound(in.p0_MPa * max(c_most, n_deep) / D.need, 'down')));
            end
        case 'tip_through'
            if D.tip_max >= D.lo && ~(isempty(in.dlo_mm) && isempty(in.dhi_mm))
                shallower('heat_tip', D.tip_max);
            else
                give('heat_tip', 'san_mm', say('heat_act_tip', bound(D.depth_hi / 0.56, 'up')));
            end
        case 'surface_hardness'
            give('heat_surface', 'surf_HV', say('heat_act_surface', c.limit));
        case 'core_hardness'
            give('heat_core', 'core_HRC', say('heat_act_core', c.limit));
    end
end

most = gbd.prod.grindStock(1, 20, D.depth_lo).most;
if carb && isempty(why) && q.stock > most + 0.005 + 1e-9
    msg = say('heat_stock_high', short(q.stock), bound(most, 'down'));
    give('heat_stock', 'stock_mm', say('heat_stock_less', bound(floor(200 * most) / 200, 'down')));
end

% ---------------------------------------------------------------- rows
rows = gbd.calc.row();
raised = say('heat_m_depth_lo_stock');
CASE = 'Gear Technology 01–02/2020, s. 60–63';
NITR = 'Sitzmann ve ark. 2022, doi 10.1007/s10010-021-00502-w';
LOAD = 'mf_casedepth.m';
if isempty(why)
    add('bH', 'b_H', D.bH, 'mm', 'Hertz');
    add('z', 'z_{max}', D.z, 'mm', LOAD);
    add('need', 'd_{need}', D.need, 'mm', LOAD);
    add('c_lo', 'd_{C,min}', c_lo, 'mm', CASE);
    add('c_hi', 'd_{C,max}', c_hi, 'mm', CASE);
    add('c_opt', 'd_{C,opt}', c_opt, 'mm', [CASE ' (ISO 6336-5)']);
    add('c_tip', 'd_{C,tip}', 0.56 * in.san_mm, 'mm', 'Gear Technology 01–02/2020, s. 62');
    add('n_lo', 'd_{N,min}', n_lo, 'mm', NITR);
    add('n_hi', 'd_{N,max}', n_hi, 'mm', NITR);
    add('n_deep', 'd_{N,deep}', n_deep, 'mm', NITR);
    add('depth_lo', 'd_{min}', D.depth_lo, 'mm', '–');
    if D.raised
        [rows(end).method_tr, rows(end).method_en] = deal(raised{:});
    end
    add('depth_hi', 'd_{max}', D.depth_hi, 'mm', '–');
    if carb                                % a nitrided tooth is not ground
        add('stock', 'q', q.stock, 'mm', '–');
        add('before_lo', 'd_{min} + q', D.before_lo, 'mm', '–');
        add('before_hi', 'd_{max} + q', D.before_hi, 'mm', '–');
        add('time', 't', D.time_h, 'h', 'Gear Technology 03–04/2016, s. 56–57');
    end
end

% ---------------------------------------------------------------- headline, summary, drawings
out.headline = gbd.calc.shared.headline(say('heat_headline'), D.depth_lo, 'mm', checks);
if ~isempty(why)
    text = say('heat_summary_none', why);
elseif carb
    text = say('heat_summary_carburize', short(D.depth_lo), short(D.depth_hi), short(q.stock), ...
        short(D.before_lo), short(D.before_hi), in.Tc_C, short(D.time_h, 2));
else
    text = say('heat_summary_nitride', short(D.depth_lo), short(D.depth_hi));
end
if ~isempty(D.fits)
    args = struct('both', {{}}, 'carburize', {{n_deep}}, 'nitride', {{short(c_most)}}, 'none', {{short(c_most), n_deep}});
    text = strcat(text, {' '}, say(['heat_fits_' D.fits], short(D.need), args.(D.fits){:}));
end
out.summary_tr = text{1};
out.summary_en = text{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = false;
if isempty(why)
    out.figures = {@(ax, lang) drawWindow(ax, lang, in.mn_mm, D)};
    if carb
        out.figures{2} = @(ax, lang) drawCarbon(ax, lang, D, q);
    end
end

    function give(code, field, action)
        % The warning of a finding on the field to change.
        warnings(end + 1) = gbd.calc.warn(code, field, 'warning', msg, action);
    end

    function deeper(code, limit)
        % A layer the user made too thin: the limit entered that sets its least depth.
        if isempty(in.dlo_mm)
            give(code, 'dhi_mm', say('heat_act_deeper_hi', bound(limit, 'up')));
        else
            give(code, 'dlo_mm', say('heat_act_deeper', bound(limit, 'up')));
        end
    end

    function shallower(code, limit)
        % A layer the user made too thick: the limit entered that sets its largest depth.
        if isempty(in.dhi_mm)
            give(code, 'dlo_mm', say('heat_act_shallower_lo', bound(limit, 'down')));
        else
            give(code, 'dhi_mm', say('heat_act_shallower', bound(limit, 'down')));
        end
    end

    function add(id, symbol, x, unit, source)
        % A result row, kept only when its value is a number.
        if isfinite(x)
            rows(end + 1) = gbd.calc.row(id, say(['heat_row_' id]), symbol, x, unit, say(['heat_m_' id]), source);
        end
    end
end

function t = short(x, n)
% A number in both languages with three significant digits, or n.
if nargin < 2
    n = 3;
end
t = {gbd.ui.fmt(x, 'tr', 'Significant', n), gbd.ui.fmt(x, 'en', 'Significant', n)};
end

function t = bound(x, way)
% A bound as shown to the reader, rounded to its safe side, in both languages.
t = {gbd.ui.fmt(x, 'tr', 'Round', way, 'Significant', 3), gbd.ui.fmt(x, 'en', 'Round', way, 'Significant', 3)};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
