function p = symbolPattern()
%SYMBOLPATTERN The regular expression of a trace symbol in a text of the trace guide.
%   p = gbd.trace.symbolPattern() matches a symbol as the tables of the trace write it:
%   one or two letters (Latin or Greek), then optionally either an underscore and its
%   subscript, letters and digits, further parts of the subscript after a comma with no
%   space, a part ending in '=' and digits (F_t1, σ_H,sp, K_Hβ,lim, ΔL_1, n_sets,N=3,
%   m_sun,2), or the tag of a stage, digits after a comma, on a symbol without a
%   subscript (N,2 and m,1: the planet count and the module of a stage when two planetary
%   stages share an entry; N and Δm stand alone). The symbol stands alone: no letter,
%   digit or underscore just before or after it, so a word of three letters or more (cos,
%   max, the words of a sentence) is none, while a word of one or two letters is, which
%   is why gbd.ui.typesetHtml sets only the symbols with a subscript or a tag and
%   gbd.trace.guideCalc replaces only those its values hold.

L = 'A-Za-zα-ωΑ-Ω';
p = ['(?<![' L '0-9_])[' L ']{1,2}(_[' L '0-9]+(,[' L '0-9]+(=[0-9]+)?)*|(,[0-9]+)+)?(?![' L '0-9_])'];
end
