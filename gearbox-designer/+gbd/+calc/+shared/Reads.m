classdef Reads < matlab.mixin.indexing.RedefinesDot
%READS The inputs of a calculation, which write down what is read of them.
%   R = gbd.calc.shared.Reads(S), S a scalar struct (the inputs of a run, res.params), stands in the place of S:
%   R.x, R.(name), R.x = v, isfield, fieldnames, rmfield, isstruct and isequaln do what they do with a struct.
%   Each field that is read, or only asked for by name, goes into a log that all copies of R share.
%   gbd.calc.shared.remember finds such an object in its key and keeps a result with the inputs that were read
%   alone. So a change of any other input does not calculate it again, and no list of these inputs is
%   kept by hand anywhere.
%
%   What this class does not know as a use of single fields counts as reading all of them (struct, comparing
%   with other inputs), or is an error, as for any object.
%   R = Reads(S) is S itself while the recording is off (gbd.calc.shared.recording) or when S is one already:
%   use gbd.calc.shared.Reads.of(S) for that.
%
%   For gbd.calc.shared.remember:
%     [key, R] = Reads.outOf(key)   the key with each Reads object in it replaced by its place, and these objects
%                                   in a cell. Cells, scalar structs and the first of a struct array are looked into
%     n = readNames(R)              what was read so far, a cellstr
%     v = valuesOf(R, n)            the values of the fields n in R, {} for one it does not have
%     noteAll(R, n)                 writes n into the log
%     tf = Reads.isIn(x)            whether such an object is in x, or in what a function in x holds. Also true where
%                                   that cannot be told: functions that hold functions, more than three deep

    properties (Access = private)
        Data
        Log
        Own = {}            % fields given or taken away since the object was made
    end

    methods (Static)
        function R = of(S)
            R = S;
            if ~isa(S, 'gbd.calc.shared.Reads') && gbd.calc.shared.recording()
                R = gbd.calc.shared.Reads(S);
            end
        end

        function [key, found] = outOf(key)
            found = {};
            if isa(key, 'gbd.calc.shared.Reads')
                found = {key};
                key = 'gbd.calc.shared.Reads';
            elseif iscell(key)
                for k = find(mayHold(key))
                    [key{k}, more] = gbd.calc.shared.Reads.outOf(key{k});
                    found = [found, more]; %#ok<AGROW>
                end
            elseif isstruct(key) && isscalar(key)
                f = fieldnames(key);
                v = reshape(struct2cell(key), 1, []);
                for k = find(mayHold(v))
                    [x, more] = gbd.calc.shared.Reads.outOf(v{k});
                    if ~isempty(more)
                        key.(f{k}) = x;
                        found = [found, more]; %#ok<AGROW>
                    end
                end
            end
        end

        function tf = isIn(x, deep)
            % A list of designs has the same fields in each: its first and last one stand for all.
            if nargin < 2
                deep = 0;
            end
            tf = false;
            if isa(x, 'gbd.calc.shared.Reads')
                tf = true;
            elseif isa(x, 'function_handle')
                w = functions(x);
                tf = isfield(w, 'workspace') && (deep >= 3 || gbd.calc.shared.Reads.isIn(w.workspace, deep + 1));
            elseif iscell(x)
                at = find(mayHold(x));
                for k = at([1:min(20, end), max(21, end - 19):end])     % of a long list its beginning and its end
                    tf = tf || gbd.calc.shared.Reads.isIn(x{k}, deep);
                end
            elseif isstruct(x) && ~isempty(x)
                for k = unique([1, numel(x)])
                    tf = tf || gbd.calc.shared.Reads.isIn(reshape(struct2cell(x(k)), 1, []), deep);
                end
            end
        end
    end

    methods
        function R = Reads(S)
            R.Data = S;
            R.Log = gbd.calc.shared.ReadLog();
        end

        function n = readNames(R)
            n = names(R.Log);
        end

        function noteAll(R, n)
            for k = 1:numel(n)
                note(R.Log, n{k});
            end
        end

        function v = valuesOf(R, n)
            v = cell(1, numel(n));
            for k = 1:numel(n)
                if strcmp(n{k}, R.Log.NAMES)
                    v{k} = {fieldnames(R.Data)};
                elseif strcmp(n{k}, R.Log.ALL)
                    v{k} = {R.Data};
                elseif isfield(R.Data, n{k})
                    v{k} = {R.Data.(n{k})};
                else
                    v{k} = {};
                end
            end
        end

        % what a struct can do

        function S = struct(varargin)
            if nargin > 1                           % a new struct with such an object in one of its fields
                S = builtin('struct', varargin{:});
                return
            end
            R = varargin{1};
            note(R.Log, R.Log.ALL);
            S = R.Data;
        end

        function tf = isstruct(~)
            tf = true;
        end

        function tf = isfield(R, name)
            n = cellstr(name);
            for k = 1:numel(n)
                if isvarname(n{k})
                    note(R.Log, n{k});
                end
            end
            tf = isfield(R.Data, name);
        end

        function n = fieldnames(R)
            note(R.Log, R.Log.NAMES);
            n = fieldnames(R.Data);
        end

        function R = rmfield(R, name)
            R.Data = rmfield(R.Data, name);         % an error for a field it does not have, as for a struct
            R.Own = union(R.Own, cellstr(name));
        end

        function tf = isequaln(A, B, varargin)
            tf = same(A, B, @isequaln);
            for x = varargin
                tf = tf && isequaln(A, x{1});
            end
        end

        function tf = isequal(A, B, varargin)
            tf = same(A, B, @isequal);
            for x = varargin
                tf = tf && isequal(A, x{1});
            end
        end
    end

    methods (Access = protected)
        function varargout = dotReference(R, op)
            note(R.Log, char(op(1).Name));
            [varargout{1:nargout}] = R.Data.(op);
        end

        function R = dotAssign(R, op, varargin)
            name = char(op(1).Name);
            if ~isscalar(op)                        % a part of it stays what it was
                note(R.Log, name);
            end
            if ~any(strcmp(R.Own, name))
                R.Own{end + 1} = name;
            end
            [R.Data.(op)] = varargin{:};
        end

        function n = dotListLength(R, op, context)
            n = listLength(R.Data, op, context);
        end
    end

    methods (Access = private)
        function tf = same(A, B, equal)
            % Two copies of the same inputs differ only in what was given or taken away since, whatever the
            % values are. Any other comparison reads everything.
            one = isa(A, 'gbd.calc.shared.Reads') && isa(B, 'gbd.calc.shared.Reads') && A.Log == B.Log;
            if ~one
                [A, B] = deal(plain(A), plain(B));
                tf = equal(A, B);
                return
            end
            tf = true;
            for name = reshape(union(A.Own, B.Own), 1, [])
                [a, b] = deal(valuesOf(A, name), valuesOf(B, name));
                if isempty(a{1}) == isempty(b{1})
                    if ~(isGone(A, name{1}) && isGone(B, name{1}))
                        note(A.Log, name{1});
                    end
                    tf = tf && equal(a, b);
                else                                % one has it and the other does not, whatever its value is
                    note(A.Log, A.Log.NAMES);
                    tf = false;
                end
            end
        end

        function tf = isGone(R, name)
            tf = any(strcmp(R.Own, name)) && ~isfield(R.Data, name);
        end
    end
end

function S = plain(S)
if isa(S, 'gbd.calc.shared.Reads')
    S = struct(S);
end
end

function tf = mayHold(c)
% Which cells of c can hold such an object: not the numbers and texts, which are most of them.
c = reshape(c, 1, []);
tf = ~(cellfun('isclass', c, 'double') | cellfun('isclass', c, 'char') | cellfun('isclass', c, 'logical') ...
    | cellfun('isclass', c, 'string') | cellfun('isclass', c, 'table'));
end
