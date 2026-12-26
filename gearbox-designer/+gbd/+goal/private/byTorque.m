function d = byTorque(T, in)
%BYTORQUE The smallest diameter of a shaft that carries each torque T [N·m] alone [mm].
%   d = byTorque(T, in): the first diameter of size_shaft without a bending moment and
%   an axial force, for arrays; Inf when none carries the torque.

[own, ~, k] = unique(T);
d = Inf(size(own));
for j = 1:numel(own)
    sh = size_shaft(own(j), 0, 0, in.K_over * own(j), 0, 0, in.shaft_d0_stage1, in);
    if ~isempty(sh)
        d(j) = sh.d_o;
    end
end
d = reshape(d(k), size(T));
end
