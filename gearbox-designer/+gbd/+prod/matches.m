function tf = matches(when, F)
%MATCHES Whether a condition of a production rule holds for a part.
%   tf = gbd.prod.matches(when, F), F the facts of the part (gbd.prod.facts)
%   gbd.prod.matches(when)              reads the condition only, for its errors
%
%   The conditions of a text are separated by commas and must all hold; '' always holds.
%     key=value, key!=value   key kind, make, mfg, heat, teeth or metal, value one of its words
%     deep_bore               a fact that is true or false: helical, deep_bore, flange,
%                             hob_clear, ring_blank
%     has:spline_seat         the part has a surface of this type
%     !deep_bore, !has:...    the opposite of either
%   Error gbd:prod:when for an unknown key, a word its key does not take or an unknown type
%   of surface, so that a slip in a rule file is never read as 'does not hold'.

[words, flags, types] = factWords();
parts = strtrim(strsplit(char(when), ',', 'CollapseDelimiters', false));
if isempty(strtrim(char(when)))
    parts = {};
end
tf = true;
for p = parts
    t = regexp(p{1}, '^(\w+)\s*(!?=)\s*(\w+)$', 'tokens', 'once');
    if ~isempty(t)
        if ~isfield(words, t{1})
            refuse(p{1}, ['the key ' t{1}]);
        elseif ~any(strcmp(t{3}, words.(t{1})))
            refuse(p{1}, ['the word ' t{3} ' of ' t{1}]);
        end
        holds = nargin < 2 || strcmp(F.(t{1}), t{3}) == strcmp(t{2}, '=');
    else
        t = regexp(p{1}, '^(!?)\s*(has:)?(\w+)$', 'tokens', 'once');
        if isempty(t)
            refuse(p{1}, 'the form');
        elseif ~isempty(t{2}) && ~any(strcmp(t{3}, types))
            refuse(p{1}, ['the surface type ' t{3}]);
        elseif isempty(t{2}) && ~any(strcmp(t{3}, flags))
            refuse(p{1}, ['the key ' t{3}]);
        end
        if nargin < 2
            holds = true;
        elseif isempty(t{2})
            holds = F.(t{3}) == isempty(t{1});
        else
            holds = any(strcmp(t{3}, F.surfaces)) == isempty(t{1});
        end
    end
    tf = tf && holds;
end
end

function refuse(part, what)
error('gbd:prod:when', 'The condition ''%s'' cannot be read: %s is not known.', part, what);
end
