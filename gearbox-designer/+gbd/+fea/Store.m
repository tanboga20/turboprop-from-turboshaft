classdef Store < handle
%STORE The finite element results at hand: those that come with the app and the user's own.
%   Q = gbd.fea.Store(own)            the user's results in the folder own, '' keeps them in
%                                     memory only (tests)
%   Q = gbd.fea.Store(own, library)   the results of the app read from another folder than
%                                     data/fea (tests)
%
%   r = find(Q, key)      the result (gbd.fea.compute) kept under that fingerprint, [] when
%                         there is none. It has two fields more: from, 'own' for one calculated
%                         on this computer or 'library' for one that came with the app, and
%                         arch
%   keep(Q, r)            a new result kept; at most MOST files, the oldest go first
%   [R, L] = engine(Q, id)   all results of a library engine and its layouts
%                         (gbd.fea.library), read once
%   s = secondsOf(Q, analysis)   how long one calculation of this analysis takes, from the
%                         results that came with the app [s]; NaN when there are none
%   A result is found by what it was calculated from (gbd.fea.fingerprint). So one that was
%   made for another design, or by an earlier version of the calculation, never appears.

    properties (Constant)
        MOST = 200
    end

    properties (SetAccess = private)
        Own         % the folder of the user's results, '' for none
        Library     % the folder of the results that come with the app
    end

    properties (Access = private)
        Kept = struct()         % the user's results of this session, by 'k' and the key
        Engines = struct()      % the results read per engine
        List                    % the table of all results that come with the app
    end

    methods
        function Q = Store(own, library)
            if nargin < 2
                library = '';
            end
            Q.Own = char(own);
            Q.Library = char(library);
            Q.List = gbd.fea.library('results', Q.Library);
        end

        function r = find(Q, key)
            r = [];
            name = ['k' key];
            if isfield(Q.Kept, name)
                r = Q.Kept.(name);
                return
            end
            file = fullfile(Q.Own, [key '.mat']);
            if ~isempty(Q.Own) && isfile(file)
                try
                    r = load(file, 'r').r;
                    Q.Kept.(name) = r;
                    return
                catch                               % a broken file: as if it were not there
                    r = [];
                end
            end
            k = find(Q.List.key == key, 1);
            if ~isempty(k)
                R = engine(Q, Q.List.engine(k));
                r = R(find(strcmp({R.key}, key), 1));
            end
        end

        function keep(Q, r)
            r.from = 'own';
            if ~isfield(r, 'arch')
                r.arch = '';
            end
            Q.Kept.(['k' r.key]) = r;
            if isempty(Q.Own)
                return
            end
            try                                     % without a place for it, this session has it
                if ~isfolder(Q.Own)
                    mkdir(Q.Own);
                end
                save(fullfile(Q.Own, [r.key '.mat']), 'r', '-v7');
                files = dir(fullfile(Q.Own, '*.mat'));
                [~, order] = sort([files.datenum], 'descend');
                for k = order(Q.MOST + 1:end)
                    delete(fullfile(Q.Own, files(k).name));
                end
            catch
            end
        end

        function [R, L] = engine(Q, id)
            name = matlab.lang.makeValidName(char(id));
            if ~isfield(Q.Engines, name)
                [R, L] = gbd.fea.library(id, Q.Library);
                if ~isempty(R)
                    [R.from] = deal('library');
                end
                Q.Engines.(name) = {R, L};
            end
            [R, L] = Q.Engines.(name){:};
        end

        function s = secondsOf(Q, analysis)
            s = Q.List.seconds(Q.List.analysis == analysis);
            s = mean(s(s > 0));                     % 0 s: values were missing, nothing was calculated
        end
    end
end
