function hv = hrcToHv(hrc)
%HRCTOHV The Vickers hardness that belongs to a Rockwell C hardness.
%   hv = gbd.prod.hrcToHv(hrc), linear between the whole numbers of the table from 20 to
%   68 HRC, NaN outside. A conversion is approximate (some 10 HV).
%   Source: G. England, hardness conversion table,
%   https://www.gordonengland.co.uk/hardness/hardness_conversion_1c.htm (read 2026-12-22).

HV = [238 243 248 254 260 266 272 279 286 294 302 310 318 327 336 345 354 363 372 382 392 402 412 423 ...
    434 446 458 471 484 498 513 528 544 560 577 595 613 633 653 674 697 720 746 772 800 832 865 900 940];
hv = interp1(20:68, HV, hrc);
end
