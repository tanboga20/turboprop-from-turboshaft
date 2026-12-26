function [in, seen, P] = ofWindow(ctx, res, all)
%OFWINDOW What the maintenance plan takes from the pages of the window.
%   [in, seen] = gbd.maint.ofWindow(ctx, res, all): ctx is the window (gbd.tools.ToolPage), res
%   its design and all the part plan the CAD pages share (gbd.tools.cad.JobState), without the
%   accessory gearbox. in is the fourth input of gbd.maint.plan, seen is what the slow part of
%   that plan depends on.
%   [in, seen, P] = gbd.maint.ofWindow(...) also gives the part plan for gbd.maint.plan: a
%   bearing in every place that has one, and the parts as the user edited them.
%   The maintenance page and the production package both use it, so their handbooks are the same.

own = toolInputs(ctx, 'production.maintenance');
in = struct('brg', chosenIn(all), 'reliability_pct', [], 'own', struct(), 'limits', struct());
if isstruct(own)
    if isfield(own, 'reliability_pct')
        in.reliability_pct = own.reliability_pct;
    end
    for f = reshape(fieldnames(own), 1, [])
        if startsWith(f{1}, 'own_')
            in.own.(extractAfter(f{1}, 4)) = own.(f{1});
        elseif startsWith(f{1}, 'limit_')
            in.limits.(extractAfter(f{1}, 6)) = own.(f{1});
        end
    end
end
in.lube = [];
if ~isempty(toolResult(ctx, 'calc.lube'))
    in.lube = toolInputs(ctx, 'calc.lube');
end
in.bolt = [];
if ~isempty(toolResult(ctx, 'calc.bolt'))
    in.bolt = struct('in', toolInputs(ctx, 'calc.bolt'), 'out', toolResult(ctx, 'calc.bolt'));
end
in.torsion = toolResult(ctx, 'advanced.torsion');
edited = toolInputs(ctx, 'cad.partedit');
seen = {res.arch, res.R.best, res.R.in, in.brg, in.lube, in.bolt, checksOf(in.torsion), edited};
if nargout > 2
    brg = gbd.maint.bearings(res, in.brg);
    P = gbd.cad.partPlan(res, struct('bearings', rmfield(brg, 'own')));
    P = gbd.cad.edit.apply(P, edited);
end
end

function B = chosenIn(plan)
% The bearings the user has chosen, from the parts of the plan the CAD pages share.
B = struct('position', {}, 'designation', {}, 'd', {}, 'D', {}, 'B', {}, 'catalog_ref', {});
for p = plan.parts(startsWith({plan.parts.id}, 'brg_') & ~[plan.parts.representative])
    b = p.bearing;
    B(end + 1) = struct('position', char(extractAfter(p.id, 'brg_')), 'designation', b.designation, 'd', b.d, 'D', b.D, ...
        'B', b.B, 'catalog_ref', b.catalog_ref); %#ok<AGROW>
end
end

function c = checksOf(out)
c = [];
if isstruct(out) && isfield(out, 'checks')
    c = out.checks;
end
end
