function V = vibration(m, links, in, cases, brief)
%VIBRATION What the vibration of a drive train takes of what its shafts and meshes stand.
%   V = gbd.calc.torsion.vibration(m, links, in) judges the model m (gbd.calc.torsion.assemble)
%   with its table links by the inputs in of gbd.calc.torsion.spec. A mode near an excitation is
%   no fault by itself: CS-E 650(f) asks for a vibration stress below the fatigue limit. So the
%   alternating torque of every link (gbd.calc.torsion.forcedResponse) is set against the one it
%   stands, links.Ta_Nm. The speed range is widened on both sides by margin_pct, by which a
%   calculated frequency may be wrong. V has a row for each case:
%     1   the best estimate, with prop_pct, gear_pct and zeta
%     2   the worst case, with the largest propeller torque and the least damping that the source
%         gives (WORST), or those of the page where they are worse
%   V = gbd.calc.torsion.vibration(m, links, in, 1) gives the best estimate only. With true as a
%   fifth input r has the torques only, for a sizing that asks for many shafts.
%     share    the largest share of the strength taken [%], NaN when no link has one
%     link     the link it is in
%     r        gbd.calc.torsion.forcedResponse of the case
%   WORST: M. A. Corbo, S. B. Malanoski, Practical Design Against Torsional Vibration, 25th
%   Turbomachinery Symposium, 1996: 15 % for a propeller, 1 % damping.

WORST = struct('prop', 0.15, 'zeta', 0.01);
if nargin < 4
    cases = 1:2;
end
brief = nargin > 4 && brief;
drive = struct('n1_rpm', in.n1_rpm, 'T1_Nm', in.T1_Nm, 'blades', in.blades, 'prop', in.prop_pct / 100, ...
    'gear', in.gear_pct / 100, 'zeta', in.zeta, ...
    'range', [in.nlo_pct * (1 - in.margin_pct / 100), in.nhi_pct * (1 + in.margin_pct / 100)] / 100);
V = struct('share', {}, 'link', {}, 'r', {});
for k = cases
    if k == 2
        drive.prop = max(drive.prop, WORST.prop);
        drive.zeta = min(drive.zeta, WORST.zeta);
    end
    r = gbd.calc.torsion.forcedResponse(m, links, drive, brief);
    [share, link] = max(100 * r.T ./ links.Ta_Nm);
    V(end + 1) = struct('share', share, 'link', link, 'r', r); %#ok<AGROW>
end
end
