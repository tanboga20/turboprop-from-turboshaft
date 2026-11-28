classdef Registry < handle
%REGISTRY Parameter values of a design study, with their sources and derived values.
%   reg = gbd.params.Registry() starts from gbd.params.definitions(): an input with a
%   default holds it (source 'varsayılan'), every other input starts unfilled ([]).
%   reg = gbd.params.Registry(defs) uses the given definitions instead (tests).
%
%   set(reg, id, value)          sets an input, source 'kullanıcı', then recomputes
%   set(reg, id, value, source)  every derived value in dependency order. value []
%                                clears the input. A number is stored as double, a
%                                choice as char. Nothing changes when set fails.
%   v = value(reg, id)           current value; a derived value is [] while one of
%                                the inputs behind it is unfilled
%   s = source(reg, id)          source of the value: the text given to set,
%                                'kullanıcı', 'varsayılan', 'hesap' for a derived
%                                value, '' for an unfilled input
%   tf = isDerived(reg, id)
%   S = toStruct(reg)            every value, field names = ids, in definition order
%   n = revision(reg)            number of successful set calls
%
%   Errors: gbd:params:derived (set on a derived id; the message names the inputs to
%   change), gbd:params:value (value of the wrong type, shape or choice),
%   gbd:params:source (source not text), gbd:params:unknown (unknown id),
%   gbd:params:definitions (malformed definitions: duplicate or unknown ids, cycles).
%   An error raised by a formula passes through unchanged, e.g. gbd:isa:range for
%   an altitude outside 0-11000 m. The registry holds no parameter-specific code:
%   every formula and dependency comes from the definitions.

    properties (Access = private)
        defs        % 1xN struct array of definitions
        index       % struct: id -> position in defs
        deps        % 1xN cell: positions of the depends of each entry
        order       % positions of the derived entries, each after what it depends on
        vals        % struct: id -> current value
        srcs        % struct: id -> source text
        rev = 0     % successful set calls
    end

    methods
        function obj = Registry(defs)
            if nargin < 1
                defs = gbd.params.definitions();
            end
            defs = reshape(defs, 1, []);
            [obj.index, obj.deps] = indexDefinitions(defs);
            obj.order = dependencyOrder(defs, obj.deps);
            obj.defs = defs;
            vals = struct();
            srcs = struct();
            for k = 1:numel(defs)
                d = defs(k);
                if strcmp(d.kind, 'derived')
                    vals.(d.id) = [];
                    srcs.(d.id) = 'hesap';
                else
                    vals.(d.id) = checkValue(d, d.default);
                    srcs.(d.id) = '';
                    if ~isempty(vals.(d.id))
                        srcs.(d.id) = 'varsayılan';
                    end
                end
            end
            obj.vals = obj.recompute(vals);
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
            updated.(d.id) = checkValue(d, newValue);
            obj.vals = obj.recompute(updated);  % a failing formula leaves everything as it was
            obj.srcs.(d.id) = char(src);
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

        function vals = recompute(obj, vals)
            % Derived values in dependency order; [] while an input they need is unfilled.
            for k = obj.order
                d = obj.defs(k);
                if any(cellfun(@(id) isempty(vals.(id)), d.depends))
                    vals.(d.id) = [];
                else
                    vals.(d.id) = d.compute(vals);
                end
            end
        end

        function ids = inputsBehind(obj, k)
            % Ids of the inputs entry k is computed from, directly or through other
            % derived values, in the order of the depends lists.
            ids = {};
            todo = obj.deps{k};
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
                d.id, d.id, formulaText(d.compute), orList(obj.inputsBehind(k)));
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
    unknown = ~ismember(defs(k).depends, {defs.id});
    if any(unknown)
        error('gbd:params:definitions', 'Parameter %s depends on unknown ids: %s.', ...
            defs(k).id, strjoin(defs(k).depends(unknown), ', '));
    end
    deps{k} = cellfun(@(id) index.(id), defs(k).depends);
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

function v = checkValue(d, v)
% The value as stored: double for a number, char for a choice, [] when cleared.
if isstring(v) && isscalar(v)
    v = char(v);
end
if (isnumeric(v) || ischar(v)) && isempty(v)
    v = [];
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

function txt = formulaText(f)
% Expression of an anonymous compute function written with parameter ids:
% '@(v)1000*v.P_TO_kW/v.omega_out_rads' becomes '1000*P_TO_kW/omega_out_rads'.
txt = func2str(f);
tok = regexp(txt, '^@\((\w+)\)(.*)$', 'tokens', 'once');
if ~isempty(tok)
    txt = regexprep(tok{2}, ['\<' tok{1} '\.'], '');
end
end

function s = orList(c)
% 'a', 'a ya da b', 'a, b ya da c'
if numel(c) < 2
    s = strjoin(c, '');
else
    s = [strjoin(c(1:end-1), ', ') ' ya da ' c{end}];
end
end
