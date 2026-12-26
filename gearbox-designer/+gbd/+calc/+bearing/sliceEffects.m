function e = sliceEffects(b, q, asked)
%SLICEEFFECTS What tilt, clearance and oil cost a roller bearing, and how much tilt it stands.
%   e = gbd.calc.bearing.sliceEffects(b, q, asked) for a bearing b in the running conditions q
%   (gbd.calc.bearing.sliceLife) with the life asked for [h]:
%     life        modified reference rating life with everything [h]
%     ideal       life without tilt, clearance and oil: rollers of this length, nothing else [h]
%     without     the life with one of them taken away, the others left: fields tilt, gap, oil
%     factor      without/life of each: how many times longer the life would be. Below 1 the
%                 oil helps the bearing
%     worst       the one that costs most ('tilt', 'gap' or 'oil')
%     tilt_most   the largest extra tilt [rad], the same at every load, that may stand in place of
%                 q.rest and still leaves the life asked for: 0 to 4', the end of the range of
%                 Formula (C.4) of ISO 16281:2025; NaN when even none is too much
%   q.rest is the part of q.tilt that does not grow with the load (0 when the field is missing:
%   then all of q.tilt is replaced).

rest = q.tilt;
if isfield(q, 'rest')
    rest = q.rest;
end
FULL = gbd.audit.limit('roller_tilt', 'N') / 60 * pi / 180;
L = @(varargin) gbd.calc.bearing.sliceLife(b, changed(q, varargin{:})).Lnm_h;
e.life = L();
e.ideal = L('tilt', 0, 'gap', 0, 'kappa', NaN);
e.without = struct('tilt', L('tilt', 0), 'gap', L('gap', 0), 'oil', L('kappa', NaN));
e.factor = structfun(@(x) x / e.life, e.without, 'UniformOutput', false);
names = fieldnames(e.factor);
[~, k] = max(cell2mat(struct2cell(e.factor)));
e.worst = names{k};

own = q.tilt - rest;                        % what stays
most = FULL - max(own);
holds = @(x) L('tilt', own + x) >= asked;
if most < 0 || ~holds(0)
    e.tilt_most = NaN;
elseif holds(most)
    e.tilt_most = most;
else
    lo = 0;
    for step = 1:14
        mid = (lo + most) / 2;
        if holds(mid)
            lo = mid;
        else
            most = mid;
        end
    end
    e.tilt_most = lo;
end
end

function q = changed(q, varargin)
for k = 1:2:numel(varargin)
    q.(varargin{k}) = varargin{k + 1};
end
end
