function [before, after] = bounds()
%BOUNDS What stands before and after a word of the glossary: no letter, digit or underscore.
%   [before, after] = gbd.terms.bounds() are the two parts of a regular expression around
%   the pattern of a form (gbd.terms.form), the same for MATLAB and the window's script.

word = 'A-Za-zçğıöşüÇĞİÖŞÜâîûα-ωΑ-Ω0-9_';
before = ['(?<![' word '])'];
after = ['(?![' word '])'];
end
