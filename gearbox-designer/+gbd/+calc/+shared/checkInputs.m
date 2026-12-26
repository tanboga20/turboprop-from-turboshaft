function [w, bad] = checkInputs(in, S, ids)
%CHECKINPUTS Warnings on the inputs of a calculator that are missing or out of range.
%   [w, bad] = gbd.calc.shared.checkInputs(in, S) checks each input of the page
%   definition S (spec()) in the input values in (a struct by input id, as the page
%   gives them to compute); [w, bad] = gbd.calc.shared.checkInputs(in, S, ids) checks
%   only the inputs whose ids are in the cellstr ids (the inputs of the selected mode).
%   w is a 1xK list of gbd.calc.warn warnings, each on the field of its input, and bad
%   the cellstr of the ids of the inputs at fault, in the order of S.inputs:
%     calc_input_missing  (warning) a number that is empty, NaN, Inf or no number; an
%                         optional number (default []) left empty is not missing. The
%                         action states its range: between lo and hi, at least lo or at
%                         most hi, by the bounds it has
%     calc_input_low      (warning) a number below lo; the action says to increase it,
%                         to at least lo
%     calc_input_high     (warning) a number above hi; the action says to decrease it,
%                         to at most hi
%     calc_input_integer  (error) a number of an input marked whole (its field integer
%                         true: a tooth, planet or bolt count) that is not a whole number;
%                         the action names the whole values next to it within [lo, hi]
%     calc_input_choice   (error) a choice that is not one of its values
%     calc_input_table    (warning) a table that is empty or holds a cell that is no
%                         number, NaN or negative
%     calc_input_cell_high  (warning) a table cell above the upper limit of its column,
%                         the custom variable property hi of the default table (Inf: no
%                         limit; a table without the property has none); it names the
%                         first such row and its column
%   The texts are those of data/strings/calc.csv with the input's label and its limits
%   in the number format of each language (gbd.calc.shared.say).

defs = reshape(S.inputs, 1, []);
if nargin > 2
    defs = defs(ismember({defs.id}, ids));
end
w = gbd.calc.warn();
bad = {};
for d = defs
    x = [];
    if isfield(in, d.id)
        x = in.(d.id);
    end
    label = {d.label_tr, d.label_en};
    code = '';
    switch d.type
        case 'number'
            if isempty(x) && isempty(d.default)
                continue
            elseif ~(isnumeric(x) && isscalar(x) && isreal(x) && isfinite(x))
                code = 'calc_input_missing';
                if ~isempty(d.lo) && ~isempty(d.hi)
                    action = gbd.calc.shared.say('calc_input_missing_action', label, d.lo, d.hi);
                elseif ~isempty(d.lo)
                    action = gbd.calc.shared.say('calc_input_missing_min', label, d.lo);
                elseif ~isempty(d.hi)
                    action = gbd.calc.shared.say('calc_input_missing_max', label, d.hi);
                else
                    action = gbd.calc.shared.say('calc_input_missing_any', label);
                end
                msg = gbd.calc.shared.say(code, label);
            elseif ~isempty(d.lo) && x < d.lo
                code = 'calc_input_low';
                msg = gbd.calc.shared.say(code, label, d.lo);
                action = gbd.calc.shared.say('calc_input_low_action', label, d.lo);
            elseif ~isempty(d.hi) && x > d.hi
                code = 'calc_input_high';
                msg = gbd.calc.shared.say(code, label, d.hi);
                action = gbd.calc.shared.say('calc_input_high_action', label, d.hi);
            elseif isfield(d, 'integer') && isequal(d.integer, true) && x ~= round(x)
                code = 'calc_input_integer';
                msg = gbd.calc.shared.say(code, label, x);
                near = unique(min(max([floor(x), ceil(x)], lowOf(d)), highOf(d)));
                if isscalar(near)
                    action = gbd.calc.shared.say('calc_input_integer_action1', label, near);
                else
                    action = gbd.calc.shared.say('calc_input_integer_action', label, near(1), near(2));
                end
            end
        case 'choice'
            if ~((ischar(x) || (isstring(x) && isscalar(x))) && any(strcmp(x, d.choices)))
                code = 'calc_input_choice';
                msg = gbd.calc.shared.say(code, label);
                action = gbd.calc.shared.say('calc_input_choice_action', label);
            end
        case 'table'
            if ~isValidTable(x)
                code = 'calc_input_table';
                msg = gbd.calc.shared.say(code, label);
                action = gbd.calc.shared.say('calc_input_table_action', label);
            else
                [row, column, hi] = highCell(x, d.default);
                if ~isempty(row)
                    code = 'calc_input_cell_high';
                    msg = gbd.calc.shared.say(code, label, row, column, hi);
                    action = gbd.calc.shared.say('calc_input_cell_high_action', row, column, hi);
                end
            end
    end
    if isempty(code)
        continue
    end
    severity = 'warning';
    if any(strcmp(code, {'calc_input_choice', 'calc_input_integer'}))
        severity = 'error';
    end
    w(end + 1) = gbd.calc.warn(code, d.id, severity, msg, action); %#ok<AGROW>
    bad{end + 1} = d.id; %#ok<AGROW>
end
end

function x = lowOf(d)
% The least whole value an input takes: its lower bound rounded up, or none.
x = -Inf;
if ~isempty(d.lo)
    x = ceil(d.lo);
end
end

function x = highOf(d)
% The largest whole value an input takes: its upper bound rounded down, or none.
x = Inf;
if ~isempty(d.hi)
    x = floor(d.hi);
end
end

function [row, column, hi] = highCell(x, default)
% The first cell of table x above the upper limit of its column (the property hi of the
% default table): its row, the column's label {tr, en} and the limit; [] without one.
[row, column, hi] = deal([]);
own = default.Properties.CustomProperties;
if ~isprop(own, 'hi')
    return
end
for k = 1:width(default)
    name = default.Properties.VariableNames{k};
    if ~ismember(name, x.Properties.VariableNames)
        continue
    end
    r = find(x.(name) > own.hi(k), 1);
    if ~isempty(r) && (isempty(row) || r < row)
        row = r;
        column = {own.label_tr{k}, own.label_en{k}};
        hi = own.hi(k);
    end
end
end

function ok = isValidTable(x)
% A table with at least one row and only numeric columns of numbers zero or above.
ok = istable(x) && height(x) > 0 && all(varfun(@isnumeric, x, 'OutputFormat', 'uniform'));
if ok
    v = x{:, :};
    ok = ~any(isnan(v(:))) && ~any(v(:) < 0);
end
end
