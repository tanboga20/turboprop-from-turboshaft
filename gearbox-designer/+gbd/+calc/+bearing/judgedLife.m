function h = judgedLife(r)
%JUDGEDLIFE The life a bearing is judged by [h].
%   h = gbd.calc.bearing.judgedLife(r) for the result r of gbd.calc.bearing.life: the modified
%   life L_nm of ISO 281 or, where the clearance of a roller bearing is known, the one with tilt
%   and clearance (ISO 16281) if it is shorter. NaN when either of them is not known.

h = r.Lnm_h;
if ~isempty(r.slice)
    h = min(h, r.Lnmr_h, 'includenan');
end
end
