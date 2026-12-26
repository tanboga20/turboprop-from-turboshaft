function [seats, at, opt] = modelOf(r, in, modes, more)
%MODELOF What gbd.calc.housingfea.housingFea needs for a housing of the tool.
%   [seats, at, opt] = gbd.calc.housingfea.modelOf(r, in, modes): r the housing with its parts
%   (gbd.calc.housingfea.readHousing), in the inputs of the tool, modes the number of frequencies.
%   seats are those of H.seats(at) that are bearings or ring seats, opt the options but for the
%   element size and the supports. Solved are the forces that some seat has, and those a stiffness needs.
%   modelOf(r, in, modes, more) also solves those marked in more, 6 x numel(H.seats).

H = r.H;
at = find(~ismember({H.seats.role}, {'pass', 'relief'}));
seats = H.seats(at);
F = vertcat(seats.F).';
is = @(role) strcmp({seats.role}, role);
asked = [is('roller'); is('roller'); is('qj'); false(2, numel(at)); is('ring')];
asked([1 2 3 6], :) = asked([1 2 3 6], :) | F ~= 0;
if nargin > 3
    asked = asked | more(:, at);
end
opt = struct('E', in.E_MPa, 'nu', in.nu, 'rho', in.rho_kgm3 * 1e-12, 'z', 0, 'outline', H.outline, ...
    'wall', H.wall, 'thin', min(structfun(@(x) x, H.thick)), 'supports', {{}}, ...
    'rigid', gbd.calc.housingfea.carried(H, at, r.pair), 'modes', modes, 'asked', asked, 'pressed', is('roller'), 'h', []);
end
