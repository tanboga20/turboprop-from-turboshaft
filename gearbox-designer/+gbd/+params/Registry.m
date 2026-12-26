classdef Registry < matlab.mixin.Copyable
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
%                                source becomes '', but for a decision about an
%                                optional input (gbd.params.decision), which stays.
%                                A number is stored as double, a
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
%                                value, '' for an unfilled input or one not given and
%                                not decided
%   tf = isDerived(reg, id)
%   S = toStruct(reg)            every value, field names = ids, in definition order
%   setAll(reg, ids, values, sources)   the same for several inputs (cells) with one recomputation at the end;
%                                when one is refused, none is set
%   n = revision(reg)            number of inputs set so far
%   C = conflicts(reg)           1xK struct array, one entry per input in conflict, in
%                                definition order, evaluated from the current values:
%                                  id      the input in conflict
%                                  with    ids of the inputs it conflicts with (cellstr)
%                                  lo, hi  its live allowed range (gbd.params.rangeOf);
%                                          NaN for a choice
%                                  unit    unit of id (definitions)
%                                  msg_tr, msg_en  the value, why it conflicts and what
%                                          to do, whole sentences in Turkish and in English, each
%                                          writing its numbers in the format of its
%                                          language (gbd.ui.fmt: 1.703,5 and 1,703.5).
%                                          The bounds of the advice are rounded inward,
%                                          an upper bound down and a lower bound up, so
%                                          a value entered as shown is allowed
%   tf = stepComplete(reg, k)    true when every input of step k is filled (optional
%                                inputs may be left out), none is in conflict, every
%                                bound they must keep is known and no data of the step
%                                that a run needs is missing
%   M = missing(reg)             1xK struct array, the data no input and no estimate gives
%                                (the needed rules of the definitions), what stops a run
%                                first, evaluated from the current values:
%                                  id      the input that would give it
%                                  step    its input step
%                                  blocks  true when no run starts without it; false when
%                                          the run leaves out what needs it
%                                  why_tr, why_en      what it is needed for
%                                  where_tr, where_en  where one usually finds it, and what
%                                          to do without it
%                                  ways    how to go on: 'enter', 'estimate', 'continuous',
%                                          'left_out' (gbd.params.definitions)
%                                  lacks   ids of the inputs an estimate still needs
%   P = explain(reg, id)         what a reader needs to resolve the conflict of input id
%                                ([] when it has none), a struct with the fields
%                                  id      the input
%                                  why_tr, why_en  why it conflicts: the reasons of its
%                                          message, without its value and its advice
%                                  told    true when the reason itself says what to do (a
%                                          check of the whole value, such as the time shares
%                                          of the mission)
%                                  fixes   1xM struct, one per input that alone resolves
%                                          it within its own live range, the others held:
%                                          id itself, then the inputs of its with list
%                                            id         the input
%                                            direction  'down', 'up', 'choose' or
%                                                       'whole' (id itself, inside its
%                                                       range but not a whole number)
%                                            bound      a value that resolves it, at its
%                                                       edge: the most it may hold
%                                                       ('down') or the least ('up');
%                                                       rounded inward as gbd.ui.fmt
%                                                       shows it (Round 'down' or 'up')
%                                                       it still does; NaN otherwise
%                                            choices    the choices that resolve it
%                                                       ('choose'); for 'whole' a struct
%                                                       array, one per value that is not
%                                                       whole (value) with the whole
%                                                       numbers next to it within the
%                                                       range (numbers); {} otherwise
%                                A value resolves it when id and the input changed are
%                                clear, a side of the live range of id known before stays
%                                known and no input clear before comes into conflict. An
%                                input whose range cannot resolve it, a row of numbers
%                                behind it and id itself when its range is empty, are left
%                                out. Another number input is searched in steps from its
%                                value towards both ends of its range, then by bisection
%                                (on copies of reg; reg itself is not changed); the edge
%                                nearest to its value is given. The edge of id's own range
%                                (rounded inward to a whole number where one is needed) is
%                                given when it resolves it, else the value nearest to it
%                                inside the range that does. The reasons of a choice rule
%                                that computes its list leave out what to choose or change.
%   reg2 = copy(reg)             an independent copy (matlab.mixin.Copyable)
%
%   A number input conflicts when it lies outside its live range (its static [lo, hi]
%   narrowed by the bound rules of the definitions) or when it must be a whole number
%   and is not, or when a check of its whole value fails (the time shares of the mission);
%   a choice input when a choice rule does not allow it. A bound that cannot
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
        rev = 0     % inputs set so far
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
            if ~isfield(defs, 'vector')             % definitions of scalars only (tests)
                [defs.vector] = deal(false);
            end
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
                if obj.optional(k) && ~isempty(gbd.params.decision(src))
                    obj.srcs.(d.id) = char(src);        % what is decided about the empty input
                end
            else
                obj.srcs.(d.id) = char(src);
            end
            obj.rev = obj.rev + 1;
        end

        function setAll(obj, ids, values, srcs)
            % Several inputs at once: the same as set(ids{i}, values{i}, srcs{i}) one after the other, but the
            % derived values are computed only once. When one of them is refused, none is set.
            [updated, sources] = deal(obj.vals, obj.srcs);
            for i = 1:numel(ids)
                k = obj.position(ids{i});
                d = obj.defs(k);
                if strcmp(d.kind, 'derived')
                    error('gbd:params:derived', '%s', obj.derivedMessage(k));
                end
                updated.(d.id) = checkValue(d, values{i}, obj.optional(k));
                sources.(d.id) = char(srcs{i});
                if obj.isBlank(k, updated.(d.id)) && ~(obj.optional(k) && ~isempty(gbd.params.decision(srcs{i})))
                    sources.(d.id) = '';
                end
            end
            [updated, bad] = obj.recompute(updated);
            [obj.vals, obj.invalid, obj.srcs] = deal(updated, bad, sources);
            obj.rev = obj.rev + numel(ids);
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
            for r = obj.lacking()
                tf = tf && ~(obj.rules(r).blocks && obj.defs(obj.index.(obj.rules(r).id)).step == k);
            end
        end

        function M = missing(obj)
            M = reshape(struct('id', {}, 'step', {}, 'blocks', {}, 'why_tr', {}, 'why_en', {}, ...
                'where_tr', {}, 'where_en', {}, 'ways', {}, 'lacks', {}), 1, 0);
            at = obj.lacking();
            if isempty(at)
                return
            end
            [~, first] = sort(~[obj.rules(at).blocks]);     % what stops a run first
            for r = obj.rules(at(first))
                lacks = {};
                if isa(r.lacks, 'function_handle')
                    lacks = r.lacks(obj.vals);
                end
                M(end+1) = struct('id', r.id, 'step', obj.defs(obj.index.(r.id)).step, ...
                    'blocks', r.blocks, 'why_tr', r.reason_tr(), 'why_en', r.reason_en(), ...
                    'where_tr', r.where_tr(), 'where_en', r.where_en(), 'ways', {r.ways}, ...
                    'lacks', {lacks}); %#ok<AGROW>
            end
        end

        function P = explain(obj, id)
            k = obj.position(id);
            d = obj.defs(k);
            P = [];
            if ~obj.violates(k)
                return
            end
            f = struct('tr', obj.textTools('tr'), 'en', obj.textTools('en'));
            x = obj.vals.(d.id);
            told = false;
            if strcmp(d.type, 'choice')
                r = obj.refusingRule(k);
                rule = obj.rules(r);
                if isa(rule.allowed, 'function_handle')
                    % its reason without what to choose or change: the fixes say that
                    [f.tr.advice, f.en.advice] = deal(false);
                    why = {rule.reason_tr(obj.vals, f.tr), rule.reason_en(obj.vals, f.en)};
                else
                    why = {rule.reason_tr, rule.reason_en};
                end
            else
                [B, broken, lo, hi, strictLo, strictHi] = obj.brokenBounds(k);
                if any(broken)
                    [why_tr, why_en] = obj.boundReasons(B, broken, f);
                    if emptyRange(lo, hi, strictLo, strictHi)
                        unit = d.unit;
                        [why_tr{end+1}, why_en{end+1}] = emptyText(lo, hi, unit, f);
                    end
                    why = {strjoin(why_tr, ' '), strjoin(why_en, ' ')};
                elseif ~(obj.whole(k) && any(x ~= round(x)))
                    r = obj.brokenCheck(k);
                    told = true;
                    why = {obj.rules(r).reason_tr(obj.vals, f.tr), obj.rules(r).reason_en(obj.vals, f.en)};
                elseif isscalar(x)
                    why = {'Bu değer tam sayı olmalı.', 'This value must be a whole number.'};
                else
                    why = {'Buradaki her sayı tam sayı olmalı.', 'Every number here must be a whole number.'};
                end
            end
            C = obj.conflicts();
            c = C(strcmp({C.id}, d.id));
            ids = unique([{d.id}, c.with], 'stable');
            before = obj.conflictMask();            % in conflict now
            fixes = noFixes();
            for m = 1:numel(ids)
                fixes = [fixes, obj.fixOf(k, obj.index.(ids{m}), before)]; %#ok<AGROW>
            end
            P = struct('id', d.id, 'why_tr', why{1}, 'why_en', why{2}, 'told', told, 'fixes', fixes);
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

        function [B, broken, lo, hi, strictLo, strictHi] = brokenBounds(obj, k)
            % The bounds of number input k (liveBounds), its live range and which bounds
            % its value breaks; an unknown side is not checked.
            x = obj.vals.(obj.defs(k).id);
            B = obj.liveBounds(k);
            [lo, hi, strictLo, strictHi] = boundsRange(B);
            known = ~isnan([lo, hi]);                      % lower side, upper side
            broken = false(size(B));
            for j = 1:numel(B)
                if ~known(1 + (B(j).side > 0))
                    continue
                end
                beyond = B(j).side * (x - B(j).value);     % > 0 outside the bound
                broken(j) = any(beyond > 0) || (B(j).strict && any(beyond == 0));
            end
        end

        function [why_tr, why_en, with] = boundReasons(obj, B, broken, f)
            % Why the value breaks the bounds B(broken), each reason once, in both
            % languages (f from textTools), and the inputs behind the rules broken.
            why_tr = {};
            why_en = {};
            with = cell(1, 0);
            for j = find(broken)
                r = B(j).rule;
                if r == 0
                    why_tr{end+1} = 'Değer izin verilen aralıkta değil.'; %#ok<AGROW>
                    why_en{end+1} = 'The value is not within the allowed range.'; %#ok<AGROW>
                else
                    why_tr{end+1} = obj.rules(r).reason_tr(obj.vals, f.tr); %#ok<AGROW>
                    why_en{end+1} = obj.rules(r).reason_en(obj.vals, f.en); %#ok<AGROW>
                    with = [with, obj.ruleWith{r}]; %#ok<AGROW>
                end
            end
            [why_tr, first] = unique(why_tr, 'stable');
            why_en = why_en(first);
        end

        function at = lacking(obj)
            % The positions of the needed rules whose data is missing now.
            at = zeros(1, 0);
            v = obj.vals;
            if isfield(obj.index, 'overhang_mm') && startsWith(obj.source('overhang_mm'), gbd.agb.fromBox())
                v.overhang_mm = NaN;                % the box's room, not the propeller's
            end
            for r = 1:numel(obj.rules)
                if strcmp(obj.rules(r).kind, 'needed') && obj.rules(r).bound(v)
                    at(end+1) = r; %#ok<AGROW>
                end
            end
        end

        function r = brokenCheck(obj, k)
            % The first check rule the value of number input k does not keep; 0 for none. A
            % check applies once its depends are given and inside their static ranges.
            for r = obj.ruleOf{k}
                rule = obj.rules(r);
                j = obj.ruleDeps{r};
                if strcmp(rule.kind, 'check') && ~any(obj.invalid([k, j])) ...
                        && ~any(arrayfun(@(p) obj.isBlank(p, obj.vals.(obj.defs(p).id)), j)) ...
                        && ~rule.bound(obj.vals)
                    return
                end
            end
            r = 0;
        end

        function r = refusingRule(obj, k)
            % The first choice rule that does not allow the current choice of input k; 0
            % when every rule allows it. A rule that computes its list applies once its
            % depends are given.
            x = obj.vals.(obj.defs(k).id);
            for r = obj.ruleOf{k}
                rule = obj.rules(r);
                if ~strcmp(rule.kind, 'choice')
                    continue
                end
                if isa(rule.allowed, 'function_handle')
                    j = obj.ruleDeps{r};
                    if ~any(arrayfun(@(p) obj.isBlank(p, obj.vals.(obj.defs(p).id)), j)) ...
                            && ~any(strcmp(x, rule.allowed(obj.vals)))
                        return
                    end
                elseif ~any(strcmp(x, rule.allowed))
                    return
                end
            end
            r = 0;
        end

        function tf = violates(obj, k)
            % Input k is in conflict now: what conflicts reports, without its texts.
            d = obj.defs(k);
            x = obj.vals.(d.id);
            if strcmp(d.kind, 'derived') || obj.isBlank(k, x)
                tf = false;
            elseif strcmp(d.type, 'number')
                [~, broken] = obj.brokenBounds(k);
                tf = any(broken) || (obj.whole(k) && any(x ~= round(x))) || obj.brokenCheck(k) > 0;
            else
                tf = obj.refusingRule(k) > 0;
            end
        end

        function fx = fixOf(obj, k, j, before)
            % How input j alone, within its own live range and the others held, resolves
            % the conflict of input k (explain; before: the inputs in conflict now): a
            % fix, or none.
            fx = noFixes();
            d = obj.defs(j);
            x = obj.vals.(d.id);
            if strcmp(d.type, 'choice')
                ok = {};
                for c = reshape(d.choices, 1, [])
                    if ~strcmp(c{1}, x) && obj.resolves(k, j, c{1}, before)
                        ok{end+1} = c{1}; %#ok<AGROW>
                    end
                end
                if ~isempty(ok)
                    fx = fixStruct(d.id, 'choose', NaN, ok);
                end
                return
            end
            [lo, hi, strictLo, strictHi] = boundsRange(obj.liveBounds(j));
            if j == k                               % its own live range
                fx = obj.ownFix(k, lo, hi, strictLo, strictHi, before);
                return
            end
            if ~isscalar(x)                         % a row of numbers is left out
                return
            end
            if isnan(lo)                            % an unknown side: the static one
                [lo, strictLo] = deal(d.lo, false);
            end
            if isnan(hi)
                [hi, strictHi] = deal(d.hi, false);
            end
            best = [];
            for e = [inward(lo, strictLo, 1), inward(hi, strictHi, -1)]
                if e == x
                    continue
                end
                b = obj.search(k, j, x, e, before);
                if isempty(b)
                    continue
                end
                if obj.whole(j)                     % the nearest whole number that resolves it
                    if e > x
                        b = ceil(b - 1e-9);
                    else
                        b = floor(b + 1e-9);
                    end
                    if ~obj.resolves(k, j, b, before)
                        continue
                    end
                end
                if isempty(best) || abs(b - x) < abs(best - x)
                    best = b;
                end
            end
            if ~isempty(best)
                fx = fixStruct(d.id, directionOf(best - x), best, {});
            end
        end

        function fx = ownFix(obj, k, lo, hi, strictLo, strictHi, before)
            % How input k itself resolves its conflict, its live range [lo, hi] (a side
            % NaN while unknown, which then does not count): down to the most or up to
            % the least the range allows, rounded inward to a whole number where one is
            % needed; when that edge puts another input into conflict, the value nearest
            % to it inside the range that does not (steps and bisection, as for the
            % other inputs; over the whole numbers for an input that must be whole,
            % wholeSearch). Inside its range but not whole: the whole numbers next to
            % each value that is not. A row of numbers gets its edge as it is.
            fx = noFixes();
            d = obj.defs(k);
            x = obj.vals.(d.id);
            if emptyRange(lo, hi, strictLo, strictHi)
                return
            end
            if ~isnan(hi) && any(x > hi | (strictHi & x == hi))
                [direction, b, far] = deal('down', inward(hi, strictHi, -1), lo);
                far(isnan(far)) = d.lo;
            elseif ~isnan(lo) && any(x < lo | (strictLo & x == lo))
                [direction, b, far] = deal('up', inward(lo, strictLo, 1), hi);
                far(isnan(far)) = d.hi;
            else
                if obj.whole(k) && any(x ~= round(x))
                    fx = obj.wholeFix(k, lo, hi, strictLo, strictHi, before);
                end
                return
            end
            if ~isscalar(x)
                fx = fixStruct(d.id, direction, b, {});
                return
            end
            b = obj.wholeInward(k, b, direction);
            if ~obj.resolves(k, k, b, before)       % the edge breaks another input
                if obj.whole(k)
                    b = obj.wholeSearch(k, b, far, before);
                else
                    b = obj.search(k, k, b, far, before);
                end
                if isempty(b)
                    return
                end
                b = obj.wholeInward(k, b, direction);
                if ~obj.resolves(k, k, b, before)
                    return
                end
            end
            fx = fixStruct(d.id, direction, b, {});
        end

        function fx = wholeFix(obj, k, lo, hi, strictLo, strictHi, before)
            % The whole numbers next to each value of input k that is not whole, within
            % its live range (a NaN side does not count); for a single number only
            % those that resolve the conflict. A fix 'whole' whose choices name each value
            % and its whole numbers; none when a value has none.
            fx = noFixes();
            d = obj.defs(k);
            x = obj.vals.(d.id);
            choices = struct('value', {}, 'numbers', {});
            for v = unique(x(x ~= round(x)))
                c = [floor(v), ceil(v)];
                c = c((isnan(lo) | c >= lo) & (isnan(hi) | c <= hi) ...
                    & ~(strictLo & c == lo) & ~(strictHi & c == hi));
                if isscalar(x)
                    c = c(arrayfun(@(n) obj.resolves(k, k, n, before), c));
                end
                if isempty(c)
                    return
                end
                choices(end + 1) = struct('value', v, 'numbers', c); %#ok<AGROW>
            end
            fx = fixStruct(d.id, 'whole', NaN, choices);
        end

        function b = wholeInward(obj, k, b, direction)
            % A bound of input k rounded inward to a whole number where k must be whole:
            % down for an upper bound ('down'), up for a lower one.
            if obj.whole(k)
                if strcmp(direction, 'down')
                    b = floor(b + 1e-9);
                else
                    b = ceil(b - 1e-9);
                end
            end
        end

        function b = search(obj, k, j, x, e, before)
            % The value of input j nearest to its value x towards the end e of its range
            % at which the conflict of input k goes: steps from x to e, then bisection
            % between the first step that resolves it and the one before; [] for none. The
            % steps find a resolving part of the range that does not reach the end.
            steps = 24;
            last = x;
            for i = 1:steps
                v = x + (e - x) * i / steps;
                if obj.resolves(k, j, v, before)
                    b = obj.edge(k, j, last, v, before);
                    return
                end
                last = v;
            end
            b = [];
        end

        function b = wholeSearch(obj, k, x, e, before)
            % The whole number of input k nearest to the whole number x towards the end
            % e of its range (rounded inward to a whole number) at which its conflict
            % goes: whole steps from x to e, every whole number while there are at most
            % as many as steps, then bisection over the whole numbers between the first
            % step that resolves it and the one before; [] for none. search would try
            % values that are not whole, which a whole input never resolves with.
            steps = 24;
            d = sign(e - x);
            n = floor(abs(e - x) + 1e-9);
            if ~isfinite(n)
                n = 1e6;
            end
            last = 0;
            for i = 1:steps
                j = ceil(n * i / steps);
                if j == last
                    continue
                end
                if obj.resolves(k, k, x + d * j, before)
                    while j - last > 1
                        m = floor((last + j) / 2);
                        if obj.resolves(k, k, x + d * m, before)
                            j = m;
                        else
                            last = m;
                        end
                    end
                    b = x + d * j;
                    return
                end
                last = j;
            end
            b = [];
        end

        function b = edge(obj, k, j, a, b, before)
            % Bisection between a value a of input j that leaves input k in conflict and
            % a value b that resolves it: the resolving end. When the value shown for it
            % (rounded inward as gbd.ui.fmt writes it) does not resolve it, the end moves
            % a little further in, so that the value shown does.
            for it = 1:80
                m = (a + b) / 2;
                if m == a || m == b || abs(b - a) <= 1e-10 * max(abs(b), 1)
                    break
                end
                if obj.resolves(k, j, m, before)
                    b = m;
                else
                    a = m;
                end
            end
            shown = gbd.ui.parseNum(gbd.ui.fmt(b, 'en', 'Round', directionOf(b - a)), 'en');
            further = b + sign(b - a) * 1e-8 * max(abs(b), 1);
            if ~obj.resolves(k, j, shown, before) && obj.resolves(k, j, further, before)
                b = further;
            end
        end

        function tf = resolves(obj, k, j, v, before)
            % With input j at v and the others held, on a copy of the registry: neither
            % input k nor j is in conflict, a side of the live range of k (a number) that
            % is known now stays known, and no input clear now (not in before) comes into
            % conflict. A change of j reaches other inputs only through their rules.
            t = copy(obj);
            t.set(obj.defs(j).id, v);
            tf = false;
            if t.violates(k) || t.violates(j)
                return
            end
            if strcmp(obj.defs(k).type, 'number')
                [lo, hi] = boundsRange(obj.liveBounds(k));
                [loNew, hiNew] = boundsRange(t.liveBounds(k));
                if (~isnan(lo) && isnan(loNew)) || (~isnan(hi) && isnan(hiNew))
                    return
                end
            end
            for p = find(~before & ~cellfun(@isempty, obj.ruleOf))
                if t.violates(p)
                    return
                end
            end
            tf = true;
        end

        function m = conflictMask(obj)
            % The inputs in conflict now, by position (violates).
            m = false(1, numel(obj.defs));
            for p = find(~strcmp({obj.defs.kind}, 'derived'))
                m(p) = obj.violates(p);
            end
        end

        function c = numberConflict(obj, k, f)
            % The conflict of number input k, or none; f.tr and f.en from textTools.
            d = obj.defs(k);
            x = obj.vals.(d.id);
            [B, broken, lo, hi, strictLo, strictHi] = obj.brokenBounds(k);
            unit = d.unit;
            now = @(g) gbd.ui.withUnit(g.num(x), unit, g.lang);    % the value as it stands
            if any(broken)
                [why_tr, why_en, with] = obj.boundReasons(B, broken, f);
                if emptyRange(lo, hi, strictLo, strictHi)
                    % no value can satisfy every bound: the inputs behind them must change
                    binding = [B.rule] > 0 & (([B.side] < 0 & [B.value] == lo) | ([B.side] > 0 & [B.value] == hi));
                    with = [with, obj.ruleWith{[B(binding).rule]}];
                    names = unique(with, 'stable');
                    [none_tr, none_en] = emptyText(lo, hi, unit, f);
                    advice_tr = sprintf('%s Şunlardan birini değiştir: %s.', none_tr, strjoin(names, ', '));
                    advice_en = sprintf('%s Change one of these: %s.', none_en, strjoin(names, ', '));
                elseif ~isscalar(x)
                    advice_tr = sprintf('Buradaki her sayı %s aralığında olmalı.', rangeText(lo, hi, unit, strictLo, strictHi, f.tr));
                    advice_en = sprintf('Every number here must be within %s.', rangeText(lo, hi, unit, strictLo, strictHi, f.en));
                else
                    upper = any(broken & [B.side] > 0);
                    if upper
                        [b_tr, b_en] = deal(gbd.ui.withUnit(f.tr.hi(hi), unit, 'tr'), gbd.ui.withUnit(f.en.hi(hi), unit, 'en'));
                        if excludedAsShown(strictHi, hi, f.en)
                            advice_tr = sprintf('Bu değeri azalt, %s altında olmalı', b_tr);
                            advice_en = sprintf('Reduce this value below %s', b_en);
                        else
                            advice_tr = sprintf('Bu değeri azalt, en çok %s olabilir', b_tr);
                            advice_en = sprintf('Reduce this value to at most %s', b_en);
                        end
                    else
                        [b_tr, b_en] = deal(gbd.ui.withUnit(f.tr.lo(lo), unit, 'tr'), gbd.ui.withUnit(f.en.lo(lo), unit, 'en'));
                        if excludedAsShown(strictLo, lo, f.en)
                            advice_tr = sprintf('Bu değeri artır, %s üstünde olmalı', b_tr);
                            advice_en = sprintf('Raise this value above %s', b_en);
                        else
                            advice_tr = sprintf('Bu değeri artır, en az %s olmalı', b_tr);
                            advice_en = sprintf('Raise this value to at least %s', b_en);
                        end
                    end
                    if ~isnan(lo) && ~isnan(hi)
                        advice_tr = sprintf('%s (izin verilen aralık %s)', advice_tr, ...
                            rangeText(lo, hi, unit, strictLo, strictHi, f.tr));
                        advice_en = sprintf('%s (allowed range %s)', advice_en, ...
                            rangeText(lo, hi, unit, strictLo, strictHi, f.en));
                    end
                    [advice_tr, advice_en] = deal([advice_tr '.'], [advice_en '.']);
                end
                c = conflict(d, unique(with, 'stable'), lo, hi, ...
                    sprintf('%s = %s. %s %s', d.id, now(f.tr), strjoin(why_tr, ' '), advice_tr), ...
                    sprintf('%s = %s. %s %s', d.id, now(f.en), strjoin(why_en, ' '), advice_en));
            elseif obj.whole(k) && any(x ~= round(x))
                range_tr = rangeText(lo, hi, unit, strictLo, strictHi, f.tr);
                range_en = rangeText(lo, hi, unit, strictLo, strictHi, f.en);
                if isscalar(x)
                    tr = sprintf('Bu değer tam sayı olmalı. %s aralığında bir tam sayı gir.', range_tr);
                    en = sprintf('This value must be a whole number. Enter a whole number within %s.', range_en);
                else
                    tr = sprintf('Buradaki her sayı tam sayı olmalı. %s aralığında tam sayılar gir.', range_tr);
                    en = sprintf('Every number here must be a whole number. Enter whole numbers within %s.', range_en);
                end
                c = conflict(d, cell(1, 0), lo, hi, ...
                    sprintf('%s = %s. %s', d.id, now(f.tr), tr), ...
                    sprintf('%s = %s. %s', d.id, now(f.en), en));
            else
                c = noConflicts();
                r = obj.brokenCheck(k);
                if r > 0
                    c = conflict(d, obj.ruleWith{r}, lo, hi, ...
                        sprintf('%s = %s. %s', d.id, now(f.tr), obj.rules(r).reason_tr(obj.vals, f.tr)), ...
                        sprintf('%s = %s. %s', d.id, now(f.en), obj.rules(r).reason_en(obj.vals, f.en)));
                end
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
            r = obj.refusingRule(k);
            if r == 0
                return
            end
            rule = obj.rules(r);
            if isa(rule.allowed, 'function_handle')
                c = conflict(d, obj.ruleWith{r}, NaN, NaN, ...
                    sprintf('%s = %s. %s', d.id, x, rule.reason_tr(obj.vals, f.tr)), ...
                    sprintf('%s = %s. %s', d.id, x, rule.reason_en(obj.vals, f.en)));
            else
                c = conflict(d, cell(1, 0), NaN, NaN, ...
                    sprintf('%s = %s. %s Şunu seç: %s.', d.id, x, rule.reason_tr, orList(rule.allowed, 'ya da')), ...
                    sprintf('%s = %s. %s Choose %s.', d.id, x, rule.reason_en, orList(rule.allowed, 'or')));
            end
        end

        function f = textTools(obj, lang)
            % Number formatting of the conflict texts in language lang (gbd.ui.fmt):
            % f.num(x); f.val(id), the current value of id with its unit; f.lo(x) and
            % f.hi(x), a lower bound rounded up and an upper bound rounded down;
            % f.short(x, limit), a computed value with three digits, more where they would
            % hide on which side of limit it stands (gbd.ui.fmtShort). The
            % rules' reason functions get the tools of their language.
            f.lang = lang;
            f.num = @(x) gbd.ui.fmt(x, lang);
            f.val = @(id) gbd.ui.withUnit(gbd.ui.fmt(obj.vals.(id), lang), obj.defs(obj.index.(id)).unit, lang);
            f.lo = @(x) gbd.ui.fmt(x, lang, 'Round', 'up');
            f.hi = @(x) gbd.ui.fmt(x, lang, 'Round', 'down');
            f.short = @(x, limit) gbd.ui.fmtShort(x, lang, limit);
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
            % e.g. "T_TO_Nm hesaplanan bir değerdir, doğrudan girilemez:
            % T_TO_Nm = 1000*P_TO_kW/omega_out_rads. Şunlardan birini değiştir: P_TO_kW, n_out_rpm."
            d = obj.defs(k);
            msg = sprintf('%s hesaplanan bir değerdir, doğrudan girilemez: %s = %s. Şunlardan birini değiştir: %s.', ...
                d.id, d.id, formulaText(d.compute), strjoin(obj.inputsBehind(obj.deps{k}), ', '));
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
            'function and its depends list. An input has neither.'], d.id);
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
        case 'check'
            ok = strcmp(d.type, 'number') && isa(rule.bound, 'function_handle') ...
                && isa(rule.reason_tr, 'function_handle') && isa(rule.reason_en, 'function_handle');
        case 'needed'
            texts = {rule.reason_tr, rule.reason_en, rule.where_tr, rule.where_en};
            ok = isa(rule.bound, 'function_handle') && iscellstr(rule.ways) && ~isempty(rule.ways) ...
                && islogical(rule.blocks) && all(cellfun(@(t) isa(t, 'function_handle'), texts));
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
    vector = d.vector;
    ok = isnumeric(v) && isreal(v) && all(isfinite(v(:))) && (isscalar(v) || (vector && isvector(v)));
    if vector
        expected = 'bir ya da birkaç sayı';
    else
        expected = 'bir sayı';
    end
    if ok
        v = double(reshape(v, 1, []));
    end
end
if ~ok
    error('gbd:params:value', '%s bu değeri alamaz. Beklenen: %s.', d.id, expected);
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

function tf = emptyRange(lo, hi, strictLo, strictHi)
% No value lies in the known range [lo, hi]: lo above hi, or the one point not allowed.
tf = ~isnan(lo) && ~isnan(hi) && (lo > hi || (lo == hi && (strictLo || strictHi)));
end

function [tr, en] = emptyText(lo, hi, unit, f)
% That no value fits between the bounds lo and hi (f from textTools).
tr = sprintf('Bu girdi için uygun değer kalmadı: en az %s, en çok %s olmalı.', ...
    gbd.ui.withUnit(f.tr.lo(lo), unit, 'tr'), gbd.ui.withUnit(f.tr.hi(hi), unit, 'tr'));
en = sprintf('No value is left for this input: it must be at least %s and at most %s.', ...
    gbd.ui.withUnit(f.en.lo(lo), unit, 'en'), gbd.ui.withUnit(f.en.hi(hi), unit, 'en'));
end

function b = inward(b, strict, direction)
% A bound moved a little inward (direction +1 for a lower bound, -1 for an upper one)
% when the bound itself is not allowed, so that it is shown rounded inward as a value
% that is (gbd.ui.fmt counts 1e-9 of a value as binary error).
if strict
    b = b + direction * 1e-8 * max(abs(b), 1);
end
end

function s = directionOf(change)
if change < 0
    s = 'down';
else
    s = 'up';
end
end

function F = noFixes()
F = reshape(struct('id', {}, 'direction', {}, 'bound', {}, 'choices', {}), 1, 0);
end

function f = fixStruct(id, direction, bound, choices)
f = struct('id', id, 'direction', direction, 'bound', bound, 'choices', {choices});
end

function C = noConflicts()
C = reshape(struct('id', {}, 'with', {}, 'lo', {}, 'hi', {}, 'unit', {}, ...
    'msg_tr', {}, 'msg_en', {}), 1, 0);
end

function c = conflict(d, with, lo, hi, tr, en)
c = struct('id', d.id, 'with', {reshape(with, 1, [])}, 'lo', lo, 'hi', hi, 'unit', d.unit, ...
    'msg_tr', tr, 'msg_en', en);
end

function s = rangeText(lo, hi, unit, strictLo, strictHi, f)
% '592,1 – 1.703,5 rpm' with the tools f of a language (textTools): the bounds rounded
% inward. A bound that is not allowed itself is named (excluded) when it is shown
% exactly (excludedAsShown).
s = gbd.ui.withUnit(sprintf('%s – %s', f.lo(lo), f.hi(hi)), unit, f.lang);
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
