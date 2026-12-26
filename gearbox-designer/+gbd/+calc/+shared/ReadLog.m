classdef ReadLog < handle
%READLOG Which inputs were read (gbd.calc.shared.Reads).
%   All copies of one Reads object write into the same log. names(L) is a cellstr of what was read since the
%   object was made: fields, and the words NAMES (the list of the fields itself) and ALL (every field).

    properties (Constant)
        NAMES = 'names__'
        ALL = 'all__'
    end

    properties (SetAccess = private)
        Seen = struct()
    end

    methods
        function note(L, name)
            if ~isfield(L.Seen, name)
                L.Seen.(name) = true;
            end
        end

        function n = names(L)
            n = reshape(fieldnames(L.Seen), 1, []);
        end
    end
end
