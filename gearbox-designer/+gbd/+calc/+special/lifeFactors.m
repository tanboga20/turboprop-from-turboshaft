function [Z, Y] = lifeFactors(N, Z_st, Y_st)
%LIFEFACTORS The strength of a tooth for a finite number of load cycles.
%   [Z, Y] = gbd.calc.special.lifeFactors(N, Z_st, Y_st) are the life factors of the flank and of
%   the tooth root for N load cycles, from their static values: Z_st holds up to 10^5 cycles, Y_st
%   up to 10^3 (ISO 6336-2 and -3, as the static check of the design takes them). From there they
%   fall in straight lines of the logarithms to 1 at 3·10^6 cycles and on to 0.85 at 10^10, the
%   value of the design for endless life. 3·10^6 is where ISO 6336-3 lets the long life of the
%   tooth root begin. The flank reaches it later in ISO 6336-2: taking the same number for it is
%   an assumption of the app that gives too little strength, not too much.
%   Source for 3·10^6: Forschung im Ingenieurwesen (2025), https://doi.org/10.1007/s10010-025-00777-3.

LONG = 3e6;
END = 1e10;
line = @(N0, y0, N1, y1) exp(interp1(log([N0 N1]), log([y0 y1]), log(N)));
Z = part(1e5, Z_st);
Y = part(1e3, Y_st);

    function y = part(N0, y0)
        if N <= N0
            y = y0;
        elseif N <= LONG
            y = line(N0, y0, LONG, 1);
        elseif N <= END
            y = line(LONG, 1, END, 0.85);
        else
            y = 0.85;
        end
    end
end
