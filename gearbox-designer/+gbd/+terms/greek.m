function G = greek()
%GREEK The Greek letters by the names TeX gives them, as the glossary reads a symbol.
%   G = gbd.terms.greek() is a struct: G.sigma is 'σ'. Of two names that end alike the longer
%   one stands first (varepsilon before epsilon), so a text can be gone through in order.

names = {'varepsilon', 'epsilon', 'vartheta', 'theta', 'varphi', 'alpha', 'beta', 'gamma', 'delta', 'zeta', 'eta', ...
    'kappa', 'lambda', 'mu', 'nu', 'xi', 'rho', 'sigma', 'tau', 'phi', 'chi', 'psi', 'omega', 'Delta', 'Sigma', ...
    'Phi', 'Psi', 'Omega'};
signs = {'ε', 'ε', 'θ', 'θ', 'φ', 'α', 'β', 'γ', 'δ', 'ζ', 'η', 'κ', 'λ', 'μ', 'ν', 'ξ', 'ρ', 'σ', 'τ', 'φ', ...
    'χ', 'ψ', 'ω', 'Δ', 'Σ', 'Φ', 'Ψ', 'Ω'};
G = cell2struct(signs, names, 2);
end
