function p = symbolPattern()
%SYMBOLPATTERN The regular expression of a trace symbol in a text of the trace guide.
%   p = gbd.trace.symbolPattern() matches a symbol as the tables of the trace write it:
%   one or two letters (Latin or Greek), then optionally an underscore and its
%   subscript, letters and digits, further parts of the subscript after a comma with no
%   space, a part ending in '=' and digits (F_t1, σ_H,sp, K_Hβ,lim, ΔL_1, n_sets,N=3, N,
%   Δm). The symbol stands alone: no letter, digit or underscore just before or after it,
%   so a word of three letters or more (cos, max, the words of a sentence) is none, while
%   a word of one or two letters is, which is why gbd.ui.typesetHtml sets only the
%   symbols with an underscore and gbd.trace.guideCalc replaces only those its values
%   hold.

L = 'A-Za-zα-ωΑ-Ω';
p = ['(?<![' L '0-9_])[' L ']{1,2}(_[' L '0-9]+(,[' L '0-9]+(=[0-9]+)?)*)?(?![' L '0-9_])'];
end
