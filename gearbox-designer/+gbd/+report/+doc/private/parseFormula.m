function tree = parseFormula(tpl)
%PARSEFORMULA A formula template as a tree (the grammar: gbd.report.doc.fill).
%   tree = parseFormula(tpl): a node has the fields op, text and args (cell of nodes):
%     num    text the number as written            sym    text the symbol
%     pi     the number π                         neg    -a
%     sum    args with their signs in text '+-'   mul    args; text the join before each
%     div    a/b                                  pow    a^b
%     func   text its name, args                  group  text '(' or '[', one arg
%     deg    a in degrees
%   Error gbd:report:formula names the place it cannot read.

FUNCTIONS = {'sqrt', 'cbrt', 'sin', 'cos', 'tan', 'asin', 'acos', 'atan', 'exp', 'ln', 'log10', 'abs', 'min', 'max'};
[tok, at] = regexp(tpl, '«[^«»]+»|\d+(\.\d+)?|[A-Za-z]+\d*|π|[-−+*·/^()\[\],°]|\S', 'match', 'start');
k = 1;
tree = expression();
if k <= numel(tok)
    fail();
end

    function n = expression()
        signs = '+';
        terms = {term()};
        while any(strcmp(peek(), {'+', '-', '−'}))
            signs(end + 1) = '+'; %#ok<AGROW>
            if ~strcmp(peek(), '+')
                signs(end) = '-';
            end
            k = k + 1;
            terms{end + 1} = term(); %#ok<AGROW>
        end
        n = terms{1};
        if numel(terms) > 1
            n = node('sum', signs, terms);
        end
    end

    function n = term()
        n = signed();
        while true
            t = peek();
            if any(strcmp(t, {'*', '·'}))
                k = k + 1;
                n = product(n, signed(), '*');
            elseif strcmp(t, '/')
                k = k + 1;
                n = node('div', '', {n, signed()});
            elseif ~isempty(t) && ~isempty(regexp(t, '^[«\dA-Za-zπ(\[]', 'once'))
                n = product(n, signed(), ' ');
            else
                return
            end
        end
    end

    function n = signed()
        if any(strcmp(peek(), {'-', '−'}))
            k = k + 1;
            n = node('neg', '', {signed()});
            return
        end
        n = primary();
        if strcmp(peek(), '°')
            k = k + 1;
            n = node('deg', '', {n});
        end
        if strcmp(peek(), '^')
            k = k + 1;
            n = node('pow', '', {n, signed()});
        end
    end

    function n = primary()
        t = peek();
        if isempty(t)
            fail();
        end
        k = k + 1;
        if t(1) == '«'
            n = node('sym', t(2:end - 1), {});
        elseif isstrprop(t(1), 'digit')
            n = node('num', t, {});
        elseif any(strcmp(t, {'π', 'pi'}))
            n = node('pi', '', {});
        elseif any(strcmp(t, {'(', '['}))
            n = node('group', t, {expression()});
            take(char(t + (t == '(') + 2 * (t == '[')));        % its closing bracket
        elseif any(strcmp(t, FUNCTIONS))
            take('(');
            args = {expression()};
            while strcmp(peek(), ',')
                k = k + 1;
                args{end + 1} = expression(); %#ok<AGROW>
            end
            take(')');
            if (numel(args) ~= 1) ~= any(strcmp(t, {'min', 'max'}))
                k = k - 1;
                fail();
            end
            n = node('func', t, args);
        else
            k = k - 1;
            fail();
        end
    end

    function t = peek()
        t = '';
        if k <= numel(tok)
            t = tok{k};
        end
    end

    function take(t)
        if ~strcmp(peek(), t)
            fail();
        end
        k = k + 1;
    end

    function fail()
        place = numel(tpl) + 1;
        if k <= numel(tok)
            place = at(k);
        end
        error('gbd:report:formula', 'The formula %s cannot be read at character %d.', tpl, place);
    end
end

function n = node(op, text, args)
n = struct('op', op, 'text', text, 'args', {args});
end

function n = product(a, b, sep)
% a times b, one node for a chain of factors; text holds the sign before each factor.
if strcmp(a.op, 'mul')
    n = a;
    n.args{end + 1} = b;
    n.text(end + 1) = sep;
else
    n = node('mul', [' ' sep], {a, b});
end
end
