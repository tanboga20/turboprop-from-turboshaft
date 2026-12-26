function r = modes(m)
%MODES The torsional natural frequencies and mode shapes of a drive train.
%   r = gbd.calc.torsion.modes(m) solves K φ = ω² M φ for the model m of
%   gbd.calc.torsion.assemble, both ends free. The rigid rotation (zero frequency) is left
%   out. r has the fields
%     f       natural frequencies, lowest first [Hz]
%     Phi     mode shapes, one per column, φ' M φ = 1
%     share   share of each link (column) in the strain energy of each mode (row)
%     main    the link with the largest share in each mode

[Phi, w] = normalModes(m.M, m.K);
Phi = Phi(:, m.motions + 1:end);
r.f = w(m.motions + 1:end) / (2 * pi);
r.Phi = Phi;
E = m.k .* (m.A * Phi).^2;
r.share = (E ./ sum(E, 1))';
[~, r.main] = max(r.share, [], 2);
end
