function L = layoutsOf(res)
%LAYOUTSOF The gear layouts of a run: which gave a design, and why the others gave none.
%   L = gbd.fea.layoutsOf(res) for a result of gbd.run is a struct array with one element per
%   layout of the catalog and the fields
%     arch                   its code, M0 to M4
%     ok                     true when the layout gave a design
%     chosen                 true for the layout the run shows
%     reason_tr, reason_en   why there is no design, '' with one
%     mass, ratio            of its design [kg] and [-], NaN without one
%   gbd.fea.designOf(res, arch) is the result with the design of another layout.

L = struct('arch', {}, 'ok', {}, 'chosen', {}, 'reason_tr', {}, 'reason_en', {}, 'mass', {}, 'ratio', {});
for c = reshape(res.candidates, 1, [])
    ok = strcmp(c.status, 'ranked') && ~isempty(c.R);
    q = struct('arch', c.code, 'ok', ok, 'chosen', ok && strcmp(c.code, res.arch), 'reason_tr', c.reason_tr, ...
        'reason_en', c.reason_en, 'mass', NaN, 'ratio', NaN);
    if ok
        q.mass = c.R.best.key.mass;
        q.ratio = c.R.best.key.ratio;
    end
    L(end + 1) = q; %#ok<AGROW>
end
end
