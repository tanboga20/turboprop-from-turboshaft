function f = sameTeeth(base)
%SAMETEETH Designs with the tooth counts of a given one, for changed inputs.
%   f = gbd.sens.sameTeeth(base) for a gbd.size.run result base is a function: [res, why] = f(reg) is the design
%   for the inputs reg (a gbd.params.Registry whose architecture is that of base), as gbd.size.run gives it,
%   with one difference: of the tooth sets of the arrangement only that of base is tried. Everything else
%   is found for the new inputs, as in every run: the module and face width of each stage, the shafts, the
%   bearings, the materials the app chooses and the housing. A search over all tooth sets takes most of the
%   time of a run, and it is left out. The design found is the lightest with these teeth, not the lightest
%   there is.
%   res is [] where this way has no answer that can stand beside base, and all teeth have to be searched:
%     the teeth do not give the gear ratio that the new inputs ask for,
%     the face width ratio is fixed: such a run searches in another way,
%     no module and width holds with these teeth, or the design gets other ones, or
%     the teeth or the planet bearings do not withstand the temperatures, and those of base do.
%   why says then in a few English words which of these it was; it is '' with a design.
%   The arrangement of base is taken from its catalogue with two of its handles replaced (gbd.arch.catalog):
%   space gives one tooth set, and run refuses a search that would try others. Nothing else differs from the
%   ordinary run, so no step can be forgotten here. One f serves all changed inputs of a sweep: what a change
%   leaves as it was is not calculated twice (gbd.calc.shared.remember).

want = teethOf(base);
C = base.catalog;
at = strcmp({C.code}, base.arch);
[space, run] = deal(C(at).space, C(at).run);
C(at).space = @(S) gbd.goal.withTeeth(space(S), want);
C(at).run = @(S, rec, varargin) ofThese(run, want, S, rec, varargin{:});
broken = ~holds(base);
f = @(reg) again(reg, C, want, broken);
end

function [res, why] = again(reg, C, want, broken)
[res, why] = deal([], '');
[~, free] = gbd.arch.stage.widths(reg.toStruct());
if ~free
    why = 'the face width ratio is fixed';
    return
end
try
    r = gbd.run(reg, 'Catalog', C);
    if r.ok
        r = gbd.size.settle(r, [], {'Catalog', C});
    end
catch err
    if ~strcmp(err.identifier, 'gbd:sens:teeth')
        rethrow(err)
    end
    why = err.message;
    return
end
if ~r.ok
    why = r.message_en;
elseif ~isequal(teethOf(r), want)
    why = 'the design got other teeth';
elseif ~broken && ~holds(r)
    why = 'the teeth or the planet bearings do not withstand the temperatures';
else
    res = r;
end
end

function tf = holds(res)
% Whether the teeth and the planet bearings withstand the temperatures of the design.
L = vertcat(gbd.size.planetLives(res).life);
tf = (isempty(L) || all(L(:, 1) >= L(:, 2))) && isempty(gbd.size.toothFault(gbd.calc.shared.oneDesign(res)));
end

function want = teethOf(res)
% The tooth counts of each stage of the design of res, in a cell, by the names of the fields of a space
% (gbd.arch.m0.space).
P = gbd.arch.parts(res);
want = {};
for k = 1:9
    key = sprintf('stage%d', k);
    p = P.planetary(strcmp({P.planetary.key}, key));
    m = P.meshes(strcmp({P.meshes.key}, key));
    if ~isempty(p)
        want{k} = struct('zs', p(1).zs, 'zp', p(1).zp, 'zr', p(1).zr, 'N', p(1).N); %#ok<AGROW>
    elseif ~isempty(m)
        want{k} = struct('z1', m(1).z1, 'z2', m(1).z2); %#ok<AGROW>
    else
        return
    end
end
end

function [R, ok, tr, en] = ofThese(run, want, S, rec, varargin)
% The run of the architecture on the designs it is given: those of a search over every face width (Wide),
% a kept search (Keep) or a chosen design (Choice). Without any it would search all tooth sets. The proof that
% no lighter design is left searches again (gbd.arch.select.prove): S.only_teeth tells it the teeth.
given = varargin(find(ismember(varargin(1:2:end), {'Wide', 'Keep', 'Choice'})) * 2);
if all(cellfun(@isempty, given))
    [R, ok] = deal([], false);
    [tr, en] = deal(gbd.ui.str('sensitivity_teeth_none', 'tr'), gbd.ui.str('sensitivity_teeth_none', 'en'));
    return
end
S.only_teeth = want;
[R, ok, tr, en] = run(S, rec, varargin{:});
end
