classdef Registry < handle
%REGISTRY Parameter values of a design study: sources, derived values and conflicts.
%   reg = gbd.params.Registry() starts from gbd.params.definitions(): an input with a
%   default holds it (source 'varsayılan'), an optional input (default NaN) starts not
%   given (NaN, source '') and every other input starts unfilled ([], source '').
%   reg = gbd.params.Registry(defs, rules) uses the given definitions and rules instead
%   (tests); rules may be left out.
%
%   set(reg, id, value)          sets an input, source 'kullanıcı', then recomputes
%   set(reg, id, value, source)  every derived value in dependency order. value []
%                                clears the input (NaN for an optional input) and its
%                                source becomes ''. A number is stored as double, a
%                                choice as char. A number outside its static range or
%                                breaking a rule is stored all the same and shows up
%                                in conflicts. Nothing changes when set fails.
%   v = value(reg, id)           current value. A derived value is [] while an input
%                                behind it is unfilled, and NaN while an input behind
%                                it is outside its static range (or not a whole number
%                                where one is needed) or it cannot be computed (no
%                                propeller speed meets the tip Mach limit); the
%                                conflicts tell why.
%   s = source(reg, id)          source of the value: the text given to set,
%                                'kullanıcı', 'varsayılan', 'hesap' for a derived
%                                value, '' for an unfilled input or one not given
%   tf = isDerived(reg, id)
%   S = toStruct(reg)            every value, field names = ids, in definition order
%   n = revision(reg)            number of successful set calls
%   C = conflicts(reg)           1xK struct array, one entry per input in conflict, in
%                                definition order, evaluated from the current values:
%                                  id      the input in conflict
%                                  with    ids of the inputs it conflicts with (cellstr)
%                                  lo, hi  its live allowed range (gbd.params.rangeOf);
%                                          NaN for a choice
%                                  unit    unit of id (definitions)
%                                  msg_tr, msg_en  the value, why it conflicts and what
%                                          to enter, in Turkish and in English, each
%                                          writing its numbers in the format of its
%                                          language (gbd.ui.fmt: 1.703,5 and 1,703.5).
%                                          The bounds of the advice are rounded inward,
%                                          an upper bound down and a lower bound up, so
%                                          a value entered as shown is allowed
%   tf = stepComplete(reg, k)    true when every input of step k is filled (optional
%                                inputs may be left out), none is in conflict and every
%                                bound they must keep is known
%
%   A number input conflicts when it lies outside its live range (its static [lo, hi]
%   narrowed by the bound rules of the definitions) or when it must be a whole number
%   and is not; a choice input when a choice rule does not allow it. A bound that cannot
%   be computed because a value it needs is in conflict leaves its side of the range
%   unknown (NaN) and unchecked until that conflict is fixed. A choice rule may compute
%   its allowed choices from other values: like a bound it applies once they are given,
%   and its conflict names the inputs behind them.
%
%   Errors: gbd:params:derived (set on a derived id; the message names the inputs to
%   change), gbd:params:value (value of the wrong type, shape or choice; NaN only for an
%   optional input), gbd:params:source (source not text), gbd:params:unknown (unknown
%   id or step), gbd:params:definitions (malformed definitions or rules: duplicate or
%   unknown ids, cycles). The registry holds no parameter-specific code: every formula,
%   dependency and rule comes from the definitions.

    properties (Access = private)
        defs        % 1xN struct array of definitions
        index       % struct: id -> position in defs
        deps        % 1xN cell: positions of the depends of each entry
        order       % positions of the derived entries, each after what it depends on
        optional    % 1xN logical: optional number input (default NaN)
        rules       % 1xM struct array of rules
        ruleOf      % 1xN cell: positions of the rules that check each entry
        ruleDeps    % 1xM cell: positions of the depends of each rule
        ruleWith    % 1xM cell: ids of the inputs behind the depends of each rule
        whole       % 1xN logical: input that must hold whole numbers
        vals        % struct: id -> current value
        invalid     % 1xN logical: input outside its static range or derived value that is NaN
        srcs        % struct: id -> source text
        rev = 0     % successful set calls
    end

    methods
        function obj = Registry(defs, rules)
            if nargin < 1
                [defs, rules] = gbd.params.definitions();
            elseif nargin < 2
                rules = struct([]);
            end
            defs = reshape(defs, 1, []);
            rules = reshape(rules, 1, []);
            [obj.index, obj.deps] = indexDefinitions(defs);
            obj.order = dependencyOrder(defs, obj.deps);
            obj.defs = defs;
            obj.optional = arrayfun(@(d) ~strcmp(d.kind, 'derived') && isequal(size(d.default), [1 1]) ...
                && isnumeric(d.default) && isnan(d.default), defs);
            [obj.ruleOf, obj.ruleDeps, obj.whole] = indexRules(rules, defs, obj.index);
            obj.rules = rules;
            obj.ruleWith = cellfun(@(j) obj.inputsBehind(j), obj.ruleDeps, 'UniformOutput', false);
            vals = struct();
            srcs = struct();
            for k = 1:numel(defs)
                d = defs(k);
                if strcmp(d.kind, 'derived')
                    vals.(d.id) = [];
                    srcs.(d.id) = 'hesap';
                else
                    vals.(d.id) = checkValue(d, d.default, obj.optional(k));
                    srcs.(d.id) = '';
                    if ~obj.isBlank(k, vals.(d.id))
                        srcs.(d.id) = 'varsayılan';
                    end
                end
            end
            [obj.vals, obj.invalid] = obj.recompute(vals);
            obj.srcs = srcs;
        end

        function set(obj, id, newValue, src)
            if nargin < 4
                src = 'kullanıcı';
            end
            k = obj.position(id);
            d = obj.defs(k);
            if strcmp(d.kind, 'derived')
                error('gbd:params:derived', '%s', obj.derivedMessage(k));
            end
            if ~((ischar(src) && (isrow(src) || isempty(src))) || (isstring(src) && isscalar(src)))
                error('gbd:params:source', 'Kaynak bir metin olmalı (%s).', d.id);
            end
            updated = obj.vals;
            updated.(d.id) = checkValue(d, newValue, obj.optional(k));
            [updated, bad] = obj.recompute(updated);  % commit only once everything is computed
            obj.vals = updated;
            obj.invalid = bad;
            if obj.isBlank(k, updated.(d.id))
                obj.srcs.(d.id) = '';
            else
                obj.srcs.(d.id) = char(src);
            end
            obj.rev = obj.rev + 1;
        end

        function v = value(obj, id)
            v = obj.vals.(obj.defs(obj.position(id)).id);
        end

        function s = source(obj, id)
            s = obj.srcs.(obj.defs(obj.position(id)).id);
        end

        function tf = isDerived(obj, id)
            tf = strcmp(obj.defs(obj.position(id)).kind, 'derived');
        end

        function S = toStruct(obj)
            S = obj.vals;
        end

        function n = revision(obj)
            n = obj.rev;
        end

        function C = conflicts(obj)
            C = noConflicts();
            f = struct('tr', obj.textTools('tr'), 'en', obj.textTools('en'));
            for k = 1:numel(obj.defs)
                d = obj.defs(k);
                if strcmp(d.kind, 'derived') || obj.isBlank(k, obj.vals.(d.id))
                    continue
                end
                if strcmp(d.type, 'number')
                    c = obj.numberConflict(k, f);
                else
                    c = obj.choiceConflict(k, f);
                end
                C = [C, c]; %#ok<AGROW>
            end
        end

        function tf = stepComplete(obj, k)
            steps = [obj.defs.step];
            if ~(isnumeric(k) && isscalar(k) && any(steps == k))
                if isnumeric(k) || ischar(k)
                    k = mat2str(k);
                else
                    k = ['<' class(k) '>'];
                end
                error('gbd:params:unknown', 'Bilinmeyen adım: %s.', k);
            end
            in = find(steps == k & ~strcmp({obj.defs.kind}, 'derived'));
            C = obj.conflicts();
            tf = ~any(ismember({obj.defs(in).id}, {C.id}));
            for j = in
                if ~tf
                    return
                end
                d = obj.defs(j);
                if isempty(obj.vals.(d.id))       % unfilled; an optional input holds NaN
                    tf = false;
                elseif strcmp(d.type, 'number')
                    [lo, hi] = boundsRange(obj.liveBounds(j));
                    tf = ~isnan(lo) && ~isnan(hi);
                end
            end
        end
    end

    methods (Hidden)
        function [lo, hi] = liveRange(obj, id)
            % The range of gbd.params.rangeOf; NaN for choices and derived values.
            k = obj.position(id);
            d = obj.defs(k);
            if strcmp(d.kind, 'derived') || ~strcmp(d.type, 'number')
                lo = NaN;
                hi = NaN;
            else
                [lo, hi] = boundsRange(obj.liveBounds(k));
            end
        end
    end

    methods (Access = private)
        function k = position(obj, id)
            if isstring(id) && isscalar(id)
                id = char(id);
            end
            if ~(ischar(id) && isrow(id) && isfield(obj.index, id))
                if ~ischar(id)
                    id = ['<' class(id) '>'];
                end
                error('gbd:params:unknown', 'Bilinmeyen parametre: %s.', id);
            end
            k = obj.index.(id);
        end

        function tf = isBlank(obj, k, x)
            % Unfilled input, or optional input not given.
            tf = isempty(x) || (obj.optional(k) && all(isnan(x)));
        end

        function tf = outsideStaticRange(obj, k, x)
            % Number input k holds x outside its static [lo, hi] or not whole where needed.
            d = obj.defs(k);
            tf = strcmp(d.type, 'number') && ~obj.isBlank(k, x) && ...
                (any(x < d.lo | x > d.hi) || (obj.whole(k) && any(x ~= round(x))));
        end

        function [vals, bad] = recompute(obj, vals)
            % Derived values in dependency order: [] while an input they need is
            % unfilled, NaN while a value they need is invalid (an input outside its
            % static range or a derived NaN). A formula only ever sees inputs inside
            % their static ranges, so it is never asked for what it cannot compute
            % (gbd.phys.isa raises an error above 11000 m).
            bad = false(1, numel(obj.defs));
            for k = find(~strcmp({obj.defs.kind}, 'derived'))
                bad(k) = obj.outsideStaticRange(k, vals.(obj.defs(k).id));
            end
            for k = obj.order
                d = obj.defs(k);
                if any(cellfun(@(id) isempty(vals.(id)), d.depends))
                    vals.(d.id) = [];
                elseif any(bad(obj.deps{k}))
                    vals.(d.id) = NaN;
                    bad(k) = true;
                else
                    vals.(d.id) = d.compute(vals);
                    bad(k) = any(isnan(vals.(d.id)));
                end
            end
        end

        function B = liveBounds(obj, k)
            % The bounds number input k must keep now: its static lo and hi, then one
            % per bound rule whose inputs are given; side -1 lower, +1 upper; rule 0 is
            % the static range; value NaN when the bound cannot be computed.
            d = obj.defs(k);
            B = struct('side', {-1, 1}, 'value', {d.lo, d.hi}, 'strict', false, 'rule', 0);
            for r = obj.ruleOf{k}
                rule = obj.rules(r);
                j = obj.ruleDeps{r};
                if ~strcmp(rule.kind, 'bound') || ...
                        any(arrayfun(@(p) obj.isBlank(p, obj.vals.(obj.defs(p).id)), j))
                    continue
                end
                b = NaN;
                if ~any(obj.invalid(j))
                    b = rule.bound(obj.vals);
                end
                B(end+1) = struct('side', 1 - 2 * any(rule.op == '>'), 'value', b, ...
                    'strict', ~any(rule.op == '='), 'rule', r); %#ok<AGROW>
            end
        end

        function c = numberConflict(obj, k, f)
            % The conflict of number input k, or none; f.tr and f.en from textTools.
            d = obj.defs(k);
            x = obj.vals.(d.id);
            B = obj.liveBounds(k);
            [lo, hi, strictLo, strictHi] = boundsRange(B);
            known = ~isnan([lo, hi]);                      % lower side, upper side
            broken = false(size(B));
            for j = 1:numel(B)
                if ~known(1 + (B(j).side > 0))             % an unknown side is not checked
                    continue
                end
                beyond = B(j).side * (x - B(j).value);     % > 0 outside the bound
                broken(j) = any(beyond > 0) || (B(j).strict && any(beyond == 0));
            end
            unit = unitText(d.unit);
            if any(broken)
                why_tr = {};
                why_en = {};
                with = cell(1, 0);
                for j = find(broken)
                    r = B(j).rule;
                    if r == 0
                        why_tr{end+1} = 'izinli aralığın dışında'; %#ok<AGROW>
                        why_en{end+1} = 'outside the allowed range'; %#ok<AGROW>
                    else
                        why_tr{end+1} = obj.rules(r).reason_tr(obj.vals, f.tr); %#ok<AGROW>
                        why_en{end+1} = obj.rules(r).reason_en(obj.vals, f.en); %#ok<AGROW>
                        with = [with, obj.ruleWith{r}]; %#ok<AGROW>
                    end
                end
                [why_tr, first] = unique(why_tr, 'stable');
                why_en = why_en(first);
                if ~isnan(lo) && ~isnan(hi) && (lo > hi || (lo == hi && (strictLo || strictHi)))
                    % no value can satisfy every bound: the inputs behind them must change
                    binding = [B.rule] > 0 & (([B.side] < 0 & [B.value] == lo) | ([B.side] > 0 & [B.value] == hi));
                    with = [with, obj.ruleWith{[B(binding).rule]}];
                    names = unique(with, 'stable');
                    advice_tr = sprintf('İzinli aralık boş (alt sınır %s%s, üst sınır %s%s); %s değiştirin', ...
                        f.tr.lo(lo), unit, f.tr.hi(hi), unit, orList(names, 'ya da'));
                    advice_en = sprintf('The allowed range is empty (lower bound %s%s, upper bound %s%s); change %s', ...
                        f.en.lo(lo), unit, f.en.hi(hi), unit, orList(names, 'or'));
                elseif ~isscalar(x)
                    advice_tr = sprintf('Her eleman %s aralığında olmalı', rangeText(lo, hi, unit, strictLo, strictHi, f.tr));
                    advice_en = sprintf('Every element must be within %s', rangeText(lo, hi, unit, strictLo, strictHi, f.en));
                else
                    upper = any(broken & [B.side] > 0);
                    if upper
                        [b_tr, b_en] = deal([f.tr.hi(hi) unit], [f.en.hi(hi) unit]);
                        if excludedAsShown(strictHi, hi, f.en)
                            advice_tr = sprintf('%s altında bir değer girin', b_tr);
                            advice_en = sprintf('Enter less than %s', b_en);
                        else
                            advice_tr = sprintf('%s ya da altında bir değer girin', b_tr);
                            advice_en = sprintf('Enter %s or less', b_en);
                        end
                    else
                        [b_tr, b_en] = deal([f.tr.lo(lo) unit], [f.en.lo(lo) unit]);
                        if excludedAsShown(strictLo, lo, f.en)
                            advice_tr = sprintf('%s üstünde bir değer girin', b_tr);
                            advice_en = sprintf('Enter more than %s', b_en);
                        else
                            advice_tr = sprintf('%s ya da üstünde bir değer girin', b_tr);
                            advice_en = sprintf('Enter %s or more', b_en);
                        end
                    end
                    if ~isnan(lo) && ~isnan(hi)
                        advice_tr = sprintf('%s (izinli aralık %s)', advice_tr, ...
                            rangeText(lo, hi, unit, strictLo, strictHi, f.tr));
                        advice_en = sprintf('%s (allowed range %s)', advice_en, ...
                            rangeText(lo, hi, unit, strictLo, strictHi, f.en));
                    end
                end
                c = conflict(d, unique(with, 'stable'), lo, hi, ...
                    sprintf('%s = %s%s, %s. %s.', d.id, f.tr.num(x), unit, strjoin(why_tr, '; '), advice_tr), ...
                    sprintf('%s = %s%s: %s. %s.', d.id, f.en.num(x), unit, strjoin(why_en, '; '), advice_en));
            elseif obj.whole(k) && any(x ~= round(x))
                range_tr = rangeText(lo, hi, unit, strictLo, strictHi, f.tr);
                range_en = rangeText(lo, hi, unit, strictLo, strictHi, f.en);
                if isscalar(x)
                    tr = sprintf('tam sayı olmalı. %s aralığında bir tam sayı girin', range_tr);
                    en = sprintf('must be a whole number. Enter a whole number within %s', range_en);
                else
                    tr = sprintf('her eleman tam sayı olmalı. %s aralığında tam sayılar girin', range_tr);
                    en = sprintf('every element must be a whole number. Enter whole numbers within %s', range_en);
                end
                c = conflict(d, cell(1, 0), lo, hi, ...
                    sprintf('%s = %s%s, %s.', d.id, f.tr.num(x), unit, tr), ...
                    sprintf('%s = %s%s: %s.', d.id, f.en.num(x), unit, en));
            else
                c = noConflicts();
            end
        end

        function c = choiceConflict(obj, k, f)
            % The first choice rule that does not allow the current choice; f.tr and
            % f.en from textTools. A rule with a fixed list names its choices; one that
            % computes its list applies once its depends are given, names the inputs
            % behind them, and its reasons give the whole text after the value.
            d = obj.defs(k);
            x = obj.vals.(d.id);
            c = noConflicts();
            for r = obj.ruleOf{k}
                rule = obj.rules(r);
                if ~strcmp(rule.kind, 'choice')
                    continue
                end
                if isa(rule.allowed, 'function_handle')
                    j = obj.ruleDeps{r};
                    if any(arrayfun(@(p) obj.isBlank(p, obj.vals.(obj.defs(p).id)), j)) ...
                            || any(strcmp(x, rule.allowed(obj.vals)))
                        continue
                    end
                    c = conflict(d, obj.ruleWith{r}, NaN, NaN, ...
                        sprintf('%s = %s, %s.', d.id, x, rule.reason_tr(obj.vals, f.tr)), ...
                        sprintf('%s = %s: %s.', d.id, x, rule.reason_en(obj.vals, f.en)));
                    return
                elseif ~any(strcmp(x, rule.allowed))
                    c = conflict(d, cell(1, 0), NaN, NaN, ...
                        sprintf('%s = %s, %s. %s seçin.', d.id, x, rule.reason_tr, orList(rule.allowed, 'ya da')), ...
                        sprintf('%s = %s: %s. Choose %s.', d.id, x, rule.reason_en, orList(rule.allowed, 'or')));
                    return
                end
            end
        end

        function f = textTools(obj, lang)
            % Number formatting of the conflict texts in language lang (gbd.ui.fmt):
            % f.num(x); f.val(id), the current value of id with its unit; f.lo(x) and
            % f.hi(x), a lower bound rounded up and an upper bound rounded down. The
            % rules' reason functions get the tools of their language.
            f.lang = lang;
            f.num = @(x) gbd.ui.fmt(x, lang);
            f.val = @(id) [gbd.ui.fmt(obj.vals.(id), lang) unitText(obj.defs(obj.index.(id)).unit)];
            f.lo = @(x) gbd.ui.fmt(x, lang, 'Round', 'up');
            f.hi = @(x) gbd.ui.fmt(x, lang, 'Round', 'down');
        end

        function ids = inputsBehind(obj, todo)
            % Ids of the inputs the entries at positions todo are computed from,
            % directly or through derived values, in the order of the depends lists.
            ids = {};
            seen = false(1, numel(obj.defs));
            while ~isempty(todo)
                j = todo(1);
                todo(1) = [];
                if seen(j)
                    continue
                end
                seen(j) = true;
                if strcmp(obj.defs(j).kind, 'derived')
                    todo = [obj.deps{j}, todo]; %#ok<AGROW>
                else
                    ids{end+1} = obj.defs(j).id; %#ok<AGROW>
                end
            end
        end

        function msg = derivedMessage(obj, k)
            % e.g. "T_TO_Nm türetilen bir değerdir, doğrudan girilemez:
            % T_TO_Nm = 1000*P_TO_kW/omega_out_rads. P_TO_kW ya da n_out_rpm değiştirin."
            d = obj.defs(k);
            msg = sprintf('%s türetilen bir değerdir, doğrudan girilemez: %s = %s. %s değiştirin.', ...
                d.id, d.id, formulaText(d.compute), orList(obj.inputsBehind(obj.deps{k}), 'ya da'));
        end
    end
end

function [index, deps] = indexDefinitions(defs)
% Position of every id and of every entry's depends; rejects malformed definitions.
kinds = {'driver', 'secondary', 'constraint', 'derived'};
index = struct();
for k = 1:numel(defs)
    d = defs(k);
    if ~isvarname(d.id) || isfield(index, d.id)
        error('gbd:params:definitions', 'Parameter id "%s" is not a valid name or is used twice.', d.id);
    end
    if ~any(strcmp(d.kind, kinds)) || ~any(strcmp(d.type, {'number', 'choice'}))
        error('gbd:params:definitions', 'Parameter %s has an unknown kind or type.', d.id);
    end
    derived = strcmp(d.kind, 'derived');
    if derived ~= isa(d.compute, 'function_handle') || derived == isempty(d.depends)
        error('gbd:params:definitions', ['Parameter %s: a derived value needs a compute ' ...
            'function and its depends list; an input has neither.'], d.id);
    end
    index.(d.id) = k;
end
deps = cell(1, numel(defs));
for k = 1:numel(defs)
    deps{k} = positionsOf(defs(k).depends, defs, index, ['Parameter ' defs(k).id]);
end
end

function j = positionsOf(ids, defs, index, owner)
% Positions of the ids an entry or a rule depends on.
unknown = ~ismember(ids, {defs.id});
if any(unknown)
    error('gbd:params:definitions', '%s depends on unknown ids: %s.', owner, strjoin(ids(unknown), ', '));
end
j = zeros(1, numel(ids));
for m = 1:numel(ids)
    j(m) = index.(ids{m});
end
end

function [ruleOf, ruleDeps, whole] = indexRules(rules, defs, index)
% Positions of the rules that check each entry and of the depends of each rule;
% rejects malformed rules.
ruleOf = repmat({zeros(1, 0)}, 1, numel(defs));
ruleDeps = cell(1, numel(rules));
whole = false(1, numel(defs));
for r = 1:numel(rules)
    rule = rules(r);
    if ~(ischar(rule.id) && isrow(rule.id) && isfield(index, rule.id))
        error('gbd:params:definitions', 'Rule %d checks an unknown id.', r);
    end
    k = index.(rule.id);
    d = defs(k);
    ruleDeps{r} = positionsOf(rule.depends, defs, index, ['The rule on ' rule.id]);
    switch rule.kind
        case 'whole'
            ok = strcmp(d.type, 'number');
            whole(k) = true;
        case 'bound'
            ok = strcmp(d.type, 'number') && any(strcmp(rule.op, {'>=', '>', '<=', '<'})) ...
                && isa(rule.bound, 'function_handle') && ~isempty(rule.depends) ...
                && isa(rule.reason_tr, 'function_handle') && isa(rule.reason_en, 'function_handle');
        case 'choice'
            if isa(rule.allowed, 'function_handle')        % computed from its depends
                ok = strcmp(d.type, 'choice') && ~isempty(rule.depends) ...
                    && isa(rule.reason_tr, 'function_handle') && isa(rule.reason_en, 'function_handle');
            else
                ok = strcmp(d.type, 'choice') && iscellstr(rule.allowed) && ~isempty(rule.allowed) ...
                    && all(ismember(rule.allowed, d.choices)) && ischar(rule.reason_tr) && ischar(rule.reason_en);
            end
        otherwise
            ok = false;
    end
    if ~ok || strcmp(d.kind, 'derived')
        error('gbd:params:definitions', 'The %s rule on %s does not fit that parameter.', rule.kind, rule.id);
    end
    ruleOf{k}(end+1) = r;
end
end

function order = dependencyOrder(defs, deps)
% Positions of the derived entries, each after every entry it depends on; among the
% entries that are ready, the one defined first comes first.
known = ~strcmp({defs.kind}, 'derived');     % inputs are known from the start
order = zeros(1, 0);
while ~all(known)
    k = find(~known & cellfun(@(j) all(known(j)), deps), 1);
    if isempty(k)
        error('gbd:params:definitions', 'Derived values depend on each other in a cycle: %s.', ...
            strjoin({defs(~known).id}, ', '));
    end
    order(end+1) = k; %#ok<AGROW>
    known(k) = true;
end
end

function v = checkValue(d, v, optional)
% The value as stored: double for a number, char for a choice, [] when cleared; NaN
% for an optional input that is cleared or given as NaN.
if isstring(v) && isscalar(v)
    v = char(v);
end
if (isnumeric(v) || ischar(v)) && isempty(v)
    v = [];
    if optional
        v = NaN;
    end
    return
end
if optional && isnumeric(v) && isscalar(v) && isnan(v)
    v = NaN;
    return
end
if strcmp(d.type, 'choice')
    ok = ischar(v) && isrow(v) && any(strcmp(v, d.choices));
    expected = ['şunlardan biri: ' strjoin(d.choices, ', ')];
else
    vector = numel(d.default) > 1;           % the default gives the shape (planet_counts)
    ok = isnumeric(v) && isreal(v) && all(isfinite(v(:))) && (isscalar(v) || (vector && isvector(v)));
    if vector
        expected = 'sonlu gerçel sayılardan bir dizi';
    else
        expected = 'sonlu bir gerçel sayı';
    end
    if ok
        v = double(reshape(v, 1, []));
    end
end
if ~ok
    error('gbd:params:value', '%s için geçersiz değer; beklenen: %s.', d.id, expected);
end
end

function [lo, hi, strictLo, strictHi] = boundsRange(B)
% The live range from the bounds of liveBounds: the highest lower bound and the lowest
% upper bound; a side is NaN when one of its bounds is unknown. strictLo / strictHi:
% the bound value itself is not allowed.
L = B([B.side] < 0);
H = B([B.side] > 0);
lo = max([L.value], [], 'includenan');
hi = min([H.value], [], 'includenan');
strictLo = any([L([L.value] == lo).strict]);
strictHi = any([H([H.value] == hi).strict]);
end

function C = noConflicts()
C = reshape(struct('id', {}, 'with', {}, 'lo', {}, 'hi', {}, 'unit', {}, ...
    'msg_tr', {}, 'msg_en', {}), 1, 0);
end

function c = conflict(d, with, lo, hi, tr, en)
c = struct('id', d.id, 'with', {reshape(with, 1, [])}, 'lo', lo, 'hi', hi, 'unit', d.unit, ...
    'msg_tr', tr, 'msg_en', en);
end

function u = unitText(unit)
% ' rpm' after a number; nothing for a pure number ('–') or a choice ('').
if isempty(unit) || strcmp(unit, '–')
    u = '';
else
    u = [' ' unit];
end
end

function s = rangeText(lo, hi, unit, strictLo, strictHi, f)
% '592,1 – 1.703,5 rpm' with the tools f of a language (textTools): the bounds rounded
% inward. A bound that is not allowed itself is named (excluded) when it is shown
% exactly (excludedAsShown).
s = sprintf('%s – %s%s', f.lo(lo), f.hi(hi), unit);
out = {};
if excludedAsShown(strictLo, lo, f)
    out{end+1} = f.lo(lo);
end
if excludedAsShown(strictHi, hi, f)
    out{end+1} = f.hi(hi);
end
if ~isempty(out)
    if strcmp(f.lang, 'tr')
        s = sprintf('%s, %s hariç', s, strjoin(out, ' ve '));
    else
        s = sprintf('%s, %s excluded', s, strjoin(out, ' and '));
    end
end
end

function tf = excludedAsShown(strict, b, f)
% A bound that is not allowed itself (strict) and is shown exactly, so the value shown
% is the excluded one. Rounded inward it is allowed as shown, and the advice need not
% exclude it.
tf = strict && strcmp(f.lo(b), f.hi(b));
end

function txt = formulaText(f)
% Expression of an anonymous compute function written with parameter ids:
% '@(v)1000*v.P_TO_kW/v.omega_out_rads' becomes '1000*P_TO_kW/omega_out_rads'.
txt = func2str(f);
tok = regexp(txt, '^@\((\w+)\)(.*)$', 'tokens', 'once');
if ~isempty(tok)
    txt = regexprep(tok{2}, ['\<' tok{1} '\.'], '');
end
end

function s = orList(c, word)
% 'a', 'a ya da b', 'a, b ya da c' (word 'ya da'; 'or' in English)
if numel(c) < 2
    s = strjoin(c, '');
else
    s = [strjoin(c(1:end-1), ', ') ' ' word ' ' c{end}];
end
end
