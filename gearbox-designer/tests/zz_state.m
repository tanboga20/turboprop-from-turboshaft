function t = zz_state()
f = findall(groot, 'Type', 'figure'); t = '';
for k = 1:numel(f)
    a = findall(f(k), 'Type', 'axes'); n = numel(findall(f(k)));
    c = findall(f(k), '-isa', 'matlab.graphics.primitive.canvas.Canvas');
    t = sprintf('%s[figure %d vis %s: %d objects, %d axes, %d canvases] ', t, k, f(k).Visible, n, numel(a), numel(c));
end
end
