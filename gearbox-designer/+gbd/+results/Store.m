classdef Store < handle
%STORE The finished designs at hand: those of this computer and those that come with the app.
%   Q = gbd.results.Store(own)            the user's designs in the folder own, beside the history;
%                                         '' keeps none
%   Q = gbd.results.Store(own, library)   the designs of the app read from another folder than
%                                         data/results (tests); 'none' for none
%
%   tf = has(Q, key)      whether a design is stored under that key (gbd.results.key)
%   e = find(Q, key)      the stored design (gbd.results.pack), [] for none, with one field more:
%                         from, 'own' for one calculated on this computer or 'library' for one that
%                         came with the app
%   keep(Q, e)            a new design kept; at most MOST files, the oldest go first
%   keepCheck(Q, key, design, A)   a full check added to the design of that key
%   keepSizes(Q, key, S)  the sizes of the housing found for that design, [] for none any more
%   T = list(Q)           the table of the designs that come with the app: engine, key, code, app,
%                         time, seconds, layout, mass_kg. Each design has a file with its row beside
%                         it (make_results), so designs made on several computers only need to be
%                         copied into one folder
%   The key names the inputs and the version of the calculation. So a design of other inputs, or of
%   an earlier version of the calculation, never appears, and nothing is said about it. A file that
%   cannot be read counts as none, and one that cannot be written stops nothing.

    properties (Constant)
        MOST = 50           % as many as the history has rows
    end

    properties (SetAccess = private)
        Own = ''            % the folder of the user's designs, '' for none
        Library = ''        % the folder of the designs that come with the app
    end

    properties (Access = private)
        List = []           % the table of the library, read once
    end

    methods
        function Q = Store(own, library)
            Q.Own = char(own);
            if nargin < 2
                library = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'results');
            end
            Q.Library = char(library);
        end

        function tf = has(Q, key)
            tf = ~isempty(key) && (isfile(ownFile(Q, key)) || any(list(Q).key == key));
        end

        function e = find(Q, key)
            e = [];
            if isempty(key)
                return
            end
            e = read(ownFile(Q, key), key, 'own');
            if isempty(e)
                T = list(Q);
                k = find(T.key == key, 1);
                if ~isempty(k)
                    e = read(fullfile(Q.Library, char(T.engine(k) + ".mat")), key, 'library');
                end
            end
        end

        function keep(Q, e)
            if isempty(Q.Own) || isempty(e.key)
                return
            end
            try
                if ~isfolder(Q.Own)
                    mkdir(Q.Own);
                end
                file = ownFile(Q, e.key);
                save([file '.part'], 'e', '-v7');           % whole or not at all
                movefile([file '.part'], file, 'f');
                files = dir(fullfile(Q.Own, '*.mat'));
                [~, order] = sort([files.datenum], 'descend');
                for k = order(Q.MOST + 1:end)
                    delete(fullfile(Q.Own, files(k).name));
                end
            catch
            end
        end

        function keepCheck(Q, key, design, A)
            if isempty(Q.Own) || isempty(key)
                return
            end
            e = find(Q, key);
            if isempty(e)
                return
            end
            k = strcmp({e.checks.design}, design);
            e.checks = [e.checks(~k), struct('design', design, 'A', A)];
            keep(Q, e);
        end

        function keepSizes(Q, key, S)
            if isempty(Q.Own) || isempty(key)
                return
            end
            e = find(Q, key);
            if isempty(e) || isequaln(e.sizes, S)
                return
            end
            e.sizes = S;
            keep(Q, e);
        end

        function T = list(Q)
            if isempty(Q.List)
                T = cell2table(cell(0, 8), 'VariableNames', ...
                    {'engine', 'key', 'code', 'app', 'time', 'seconds', 'layout', 'mass_kg'});
                T.key = strings(0, 1);
                for d = dir(fullfile(Q.Library, '*.csv')).'
                    row = readtable(fullfile(Q.Library, d.name), 'Delimiter', ';', 'TextType', 'string', ...
                        'Format', '%s%s%s%s%s%f%s%f', 'Encoding', 'UTF-8');
                    if isempty(T)
                        T = row;
                    else
                        T = [T; row]; %#ok<AGROW> a row per engine
                    end
                end
                Q.List = T;
            end
            T = Q.List;
        end
    end

    methods (Access = private)
        function f = ownFile(Q, key)
            f = '';
            if ~isempty(Q.Own)
                f = fullfile(Q.Own, [key '.mat']);
            end
        end
    end
end

function e = read(file, key, from)
% The stored design of a file, [] for none, for a broken file and for another design.
e = [];
if isempty(file) || ~isfile(file)
    return
end
try
    e = load(file, 'e').e;
    if ~isfield(e, 'from')              % one of the app stays one when a check is kept with it
        e.from = from;
    end
    if ~strcmp(e.key, key)
        e = [];
    end
catch
    e = [];
end
end
