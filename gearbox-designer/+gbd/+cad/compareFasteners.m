function C = compareFasteners(P, folder)
%COMPAREFASTENERS The assembly with bolts, nuts, washers and pins against its plan.
%   C = gbd.cad.compareFasteners(P, folder): P the part plan of the job, folder the job folder with
%   the report GeriOkuma/<X.file>.csv, X of gbd.cad.fastenerPlan. C has the fields and the rows of
%   gbd.cad.compareProduct, [] for a plan without such a product, and besides them
%     rows       'pieces' after the report: the kinds of pieces the parts catalogue of CATIA had,
%                limit how many the plan has. Not evaluated when there is one it did not have, and
%                the reason names it with its size. Such a piece is left out of the product and
%                so out of the other rows
%     catalogue  false when this CATIA was installed without the parts catalogue. The row
%                'catalogue' then stands alone and says so, not evaluated: the product is not made
%     absent     sizes of the kinds left out, {'ISO 8734 4x40'}

C = [];
X = gbd.cad.fastenerPlan(P);
if isempty(X)
    return
end
[ok, absent, locked, there] = deal({}, {}, {}, true);
file = fullfile(char(folder), 'GeriOkuma', [X.file '.csv']);
whole = false;
if isfile(file)
    try
        RB = gbd.cad.readback(file);
        whole = RB.complete && strcmp(RB.part, X.file);
    catch                                   % compareProduct names what is wrong with the report
    end
end
if whole
    there = ~isequal(RB.catalogue, 0);
    got = strcmp({RB.pieces.result}, 'ok');
    ok = {RB.pieces(got).name};
    locked = {RB.pieces(strcmp({RB.pieces.result}, 'in_use')).name};
    absent = setdiff({RB.pieces(~got).name}, locked, 'stable');
    keep = ~ismember({X.instances.file}, [absent, locked]);
    X.instances = X.instances(keep);
    X.constraints = X.constraints(keep);
end
if there
    C = gbd.cad.compareProduct(struct('fasteners', X), folder, 'fasteners');
else
    none = gbd.calc.check('catalogue', say('cadassembly_catalogue'), 'not_evaluated', 0, 1, '', say('cadassembly_catalogue_none'));
    C = struct('id', X.id, 'state', 'not_evaluated', 'rows', none, 'missing', {cell(1, 0)}, 'extra', {cell(1, 0)}, ...
        'planned', numel(X.constraints), 'created', 0, 'text_tr', none.reason_tr, 'text_en', none.reason_en);
end
C.catalogue = there;
C.absent = sizesOf(absent);
if ~(whole && there)
    return
end
[state, why] = deal('pass', {'', ''});
if ~isempty([absent, locked])
    state = 'not_evaluated';
    if ~isempty(absent)
        why = say('cadassembly_pieces_absent', strjoin(C.absent, ', '));
    end
    if ~isempty(locked)
        why = strtrim(strcat(why, {' '}, say('cadassembly_pieces_in_use', strjoin(sizesOf(locked), ', '))));
    end
end
row = gbd.calc.check('pieces', say('cadassembly_pieces'), state, numel(ok), numel(ok) + numel(absent) + numel(locked), '', why);
C.rows = [C.rows(1), row, C.rows(2:end)];
C.state = gbd.calc.shared.overallState(C.rows);

    function s = sizesOf(names)
        s = cellfun(@(n) RB.pieces(strcmp({RB.pieces.name}, n)).size, reshape(names, 1, []), 'UniformOutput', false);
    end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
