function cut = endRelief(D_w, L_w, x)
%ENDRELIEF How much the radius of a bearing roller gets smaller towards its ends.
%   cut = gbd.calc.bearing.endRelief(D_w, L_w, x) for the diameter D_w and the length L_w of the
%   roller [mm] at the places x from its middle [mm, |x| < L_w/2]: the reference profiles of
%   ISO 16281:2025, Annex B, (B.7) up to L_w = 2.5 D_w, (B.8) and (B.9) for longer rollers [mm].
%   D_w and L_w may be arrays that go together with x.
%   The life (gbd.calc.bearing.sliceLife), the part list and the drawings use the same profile.

short = L_w <= 2.5 * D_w;
t = max(2 * abs(x) - (L_w - 2.5 * D_w), 0) ./ (2.5 * D_w);
cut = short .* (0.00035 * D_w .* log(1 ./ (1 - (2 * x ./ L_w).^2))) + ~short .* (0.0005 * D_w .* log(1 ./ (1 - t.^2)));
end
