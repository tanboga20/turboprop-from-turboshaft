function zbis(n)
% which input makes the reducer jump when it is disturbed by 1e-12
addpath('tests');
reg = gbd.accept.inputsOf(n); r = gbd.run(reg); m0 = r.R.best.mass.total;
fprintf('@@ %s %.9f %s\n', n, m0, short(r.R.best.key));
p = reg.toStruct();
for f = fieldnames(p).'
    v = p.(f{1});
    if isnumeric(v) && isscalar(v) && isfinite(v) && (v ~= round(v) || abs(v) >= 100)
        for s = [1 -1]
            reg = gbd.accept.inputsOf(n);
            try
                reg.set(f{1}, v * (1 + s * 1e-12)); q = gbd.run(reg);
                if isempty(q.R.best)
                    fprintf('@@ %s = %.15g %+d: NO DESIGN\n', f{1}, v, s);
                elseif abs(q.R.best.mass.total - m0) > 1e-6
                    fprintf('@@ %s = %.15g %+d: %.6f %s\n', f{1}, v, s, q.R.best.mass.total, short(q.R.best.key));
                end
            catch e
                fprintf('@@ %s %s\n', f{1}, e.message(1:min(end, 90)));
            end
        end
    end
end
fprintf('@@ %s end\n', n);
end

function s = short(k)
s = jsonencode(k); s = s(1:min(end, 420));
end
