function V = turnedVolume(seg)
%TURNEDVOLUME The volume of a turned part [mm³] by Pappus: 2 pi rc A of its profile.

[A, rc] = gbd.cad.profileArea(seg);
V = 2 * pi * rc * A;
end
