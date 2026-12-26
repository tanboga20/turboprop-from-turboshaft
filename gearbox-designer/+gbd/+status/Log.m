classdef Log < handle
%LOG What each finished step was done for, in this session.
%   L = gbd.status.Log() keeps for each cell of the table (gbd.status.table) that was complete once the
%   mark of what the step gave and the snapshot of the design then (gbd.status.snapshot).
%
%   note(L, cell, mark, snap)   the step of the cell is complete. The first snapshot of a mark stays
%   s = of(L, cell, mark)       the snapshot of the cell, [] for none; with mark only when it is the
%                               one kept
%   leave(L, F)                 the design of the facts F (gbd.status.facts) is about to change: what is
%                               complete now is noted. The finite element analyses of a design whose
%                               keys are not known are looked up later, by catchUp
%   catchUp(L)                  looks them up, before the table of the design shown
%   clear(L)                    another project
%   Nothing of it goes into the project file: a design opened later shows what its files and
%   results say.

    properties (SetAccess = private)
        Cells = struct()        % '<row>_<column>' -> struct mark, snap
        Left = {}               % the facts of the last designs left, whose analyses are not looked up yet
    end

    methods
        function note(L, cell, mark, snap)
            if isempty(of(L, cell, mark))
                L.Cells.(cell) = struct('mark', mark, 'snap', snap);
            end
        end

        function s = of(L, cell, mark)
            s = [];
            if isfield(L.Cells, cell) && (nargin < 3 || strcmp(L.Cells.(cell).mark, mark))
                s = L.Cells.(cell).snap;
            end
        end

        function leave(L, F)
            gbd.status.table(F, L);
            if ~isempty(F.res) && isempty(F.fea)
                L.Left = [L.Left(max(1, end - 1):end), {F}];
            end
        end

        function catchUp(L)
            for F = L.Left
                f = F{1};
                f.fea = gbd.status.feaOf(f.res, f.store, f.snap.sized);
                f.check = [];                       % what the check says was noted when it was left
                now = L.Cells;
                gbd.status.table(f, L);
                for c = fieldnames(now).'           % only the analyses are new
                    if ~endsWith(c{1}, '_fea')
                        L.Cells.(c{1}) = now.(c{1});
                    end
                end
            end
            L.Left = {};
        end

        function clear(L)
            L.Cells = struct();
            L.Left = {};
        end
    end
end
