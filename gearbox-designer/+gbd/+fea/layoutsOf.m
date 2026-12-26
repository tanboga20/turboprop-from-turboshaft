function L = layoutsOf(res)
%LAYOUTSOF The gear layouts of a run: which gave a design, and why the others gave none.
%   L = gbd.fea.layoutsOf(res) for a result of gbd.run is a struct array with one element per
%   layout of the catalog and the fields
%     arch                   its code, M0 to M4
%     ok                     true when the layout gave a design
%     chosen                 true for the layout the run shows
%     reason_tr, reason_en   why there is no design, '' with one
%     mass, ratio            of its design [kg] and [-], NaN without one
%     left                   why the run did not try it: 'choice' when only a choice of the inputs
%                            leaves it out (place of the axis, sense of rotation, arrangement),
%                            'goal' when a design of another arrangement was chosen for a goal;
%                            '' for the others, also when it cannot give the ratio
%   gbd.fea.designOf(res, arch) is the result with the design of another layout.

L = struct('arch', {}, 'ok', {}, 'chosen', {}, 'reason_tr', {}, 'reason_en', {}, 'mass', {}, 'ratio', {}, 'left', {});
for c = reshape(res.candidates, 1, [])
    ok = strcmp(c.status, 'ranked') && ~isempty(c.R);
    q = struct('arch', c.code, 'ok', ok, 'chosen', ok && strcmp(c.code, res.arch), 'reason_tr', c.reason_tr, ...
        'reason_en', c.reason_en, 'mass', NaN, 'ratio', NaN, 'left', left(res, c));
    if ok
        q.mass = gbd.arch.massOf(c.R.best);
        q.ratio = c.R.best.key.ratio;
    end
    L(end + 1) = q; %#ok<AGROW>
end
end

function w = left(res, c)
w = '';
switch c.status
    case 'not_requested'
        w = 'choice';
        if strcmp(c.reason_tr, gbd.ui.str('goal_other_arrangement', 'tr'))
            w = 'goal';
        end
    case 'screened'
        a = gbd.arch.byCode(gbd.arch.catalog(), c.code);
        ratio = res.params.n_out_rpm / res.params.n_prop_rpm;
        if a.window(1) <= ratio && ratio <= a.window(2)
            w = 'choice';
        end
end
end
