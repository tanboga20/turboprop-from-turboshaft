# encoding: utf-8
"""tablo.py - puts the app's blade calculation beside Fluent's and writes the loads for a structural analysis.

Started by 1_FLUENT.bat with the Python that comes with ANSYS. It reads
  veri/uygulama.csv     the flight point, the app's results and the edges of the strips along the blade
  sonuc/pal_yuzey.csv   pressure and wall shear on every face of the blade, from Fluent
  sonuc/gidis.out       thrust and torque of one blade after every iteration, from Fluent
and writes into sonuc
  karsilastirma.txt     the comparison
  pal_yuku.csv          the air's load along ONE blade, and the cut forces at every radius
  gobek_yuku.csv        the forces and moments of one blade and of the propeller at the propeller axis
  yukler.inp            the same numbers as parameters of ANSYS Mechanical APDL
Axes: z along the shaft, with the air; x along the blade from the shaft axis outwards; the blades turn
right-handed round z. SI units.
"""
import csv
import math
import os
import sys

HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORDS = {
    'tr': {
        'title': 'Pervane palı: uygulamanın hesabı ve Fluent',
        'compare': 'Başka bir programın kendi modeli',
        'inputs': 'Palın biçimi, açısı ve ağ uygulamadan gelir. İtki ve tork Fluent\'e verilmez, Fluent onları kendisi bulur.',
        'point': 'Uçuş noktası: %s m/s, %s m yükseklik, %s dev/dk, pal açısı %s° (yarıçapın %%75\'inde)',
        'mesh': 'Fluent ağı: %s hücre, bir pal için. %s yineleme yapıldı.',
        'app': 'uygulama', 'fluent': 'Fluent', 'diff': 'fark %',
        'rows': ['İtki [N]', 'Tork [Nm]', 'Güç [kW]', 'İtki katsayısı CT', 'Güç katsayısı CP', 'Verim'],
        'along': 'Bir pal boyunca yük',
        'heads': ['r/R', 'itki [N/m]', 'tork [Nm/m]'],
        'hub': 'Bir palın göbeğe verdiği moment, pervane ekseninde',
        'moments': ['İtkiden gelen eğilme momenti [Nm]', 'Torktan gelen eğilme momenti [Nm]'],
        'skin': 'Fluent torkunda sürtünmenin payı %%%s. Kalanı basınçtan gelir.',
        'settled': 'Çözüm oturdu. Sayılar son %d yinelemenin ortalamasıdır. Bu yinelemelerde itki %%%s, tork %%%s oynadı.',
        'moving': 'DİKKAT: çözüm oturmadı. Son %d yinelemede itki %%%s, tork %%%s oynadı. Sayılar kesin değildir.',
        'last': 'Pal boyunca yük ve yük dosyaları son yinelemeye aittir. Oradaki itki ortalamadan %%%s ayrılır.',
        'layer': 'Pala değen ilk hücrenin yüksekliği: y+ ortalama %s, en çok %s (1 dolayı iyidir). Palın uç yüzü bu sayılarda yoktur.',
        'odd': 'DİKKAT: yüzeydeki yüklerin toplamı Fluent\'in kendi toplamından %%%s ayrılıyor. Yük dosyalarını kullanma.',
        'notes': ['İki hesap aynı pal açısıyla yapıldı. Fark, Fluent sonucunun uygulamadan yüzde kaç büyük olduğudur.',
                  'İkisi de pervaneyi tek başına alır. Gövde, kanat ve motor kaportası yoktur.'],
        'end': 'Tablo hazır: ',
    },
    'en': {
        'title': 'Propeller blade: the calculation of the app and Fluent',
        'compare': 'Another program\'s own model',
        'inputs': 'Shape, angle and mesh of the blade come from the app. Thrust and torque are not given to Fluent, it finds them itself.',
        'point': 'Flight point: %s m/s, %s m altitude, %s rpm, blade angle %s° (at 75 %% of the radius)',
        'mesh': 'Mesh of Fluent: %s cells for one blade. %s iterations were made.',
        'app': 'app', 'fluent': 'Fluent', 'diff': 'diff. %',
        'rows': ['Thrust [N]', 'Torque [Nm]', 'Power [kW]', 'Thrust coefficient CT', 'Power coefficient CP', 'Efficiency'],
        'along': 'Load along one blade',
        'heads': ['r/R', 'thrust [N/m]', 'torque [Nm/m]'],
        'hub': 'Moment one blade puts on the hub, at the propeller axis',
        'moments': ['Bending moment from the thrust [Nm]', 'Bending moment from the torque [Nm]'],
        'skin': '%s %% of the torque in Fluent comes from friction, the rest from pressure.',
        'settled': 'The solution has settled. The numbers are the mean of the last %d iterations, in which the thrust swung by %s %%, '
                   'the torque by %s %%.',
        'moving': 'CAUTION: the solution has not settled. In the last %d iterations the thrust swung by %s %%, '
                  'the torque by %s %%. The numbers are not final.',
        'last': 'The load along the blade and the load files belong to the last iteration. Its thrust is %s %% off the mean.',
        'layer': 'Height of the first cell on the blade: y+ is %s on average and %s at most (about 1 is good). The end face of the tip is left out.',
        'odd': 'CAUTION: the sum of the loads on the surface is %s %% off the total of Fluent. Do not use the load files.',
        'notes': ['Both calculations use the same blade angle. The difference says how much larger the result of Fluent is.',
                  'Both take the propeller alone, without fuselage, wing and engine cowling.'],
        'end': 'The table is ready: ',
    },
}
LAST = 100          # thrust and torque are the mean of so many iterations
STILL = 0.002       # settled: that mean has moved by no more in as many iterations
SWING = 0.05        # and the values themselves have swung by no more in them


def path(*names):
    return os.path.join(HOME, *names)


def app_values():
    """the numbers of the app by their names, and its strips along the blade"""
    values, strips = {}, []
    with open(path('veri', 'uygulama.csv'), encoding='utf-8-sig') as file:
        for row in csv.reader(file, delimiter=';'):
            if row and row[0] == 'strip':
                strips.append([float(v) for v in row[1:]])
            elif len(row) > 1:
                values[row[0]] = float(row[1])
    return values, strips


def surface():
    """centre and force of every face of the blade: pressure square to it, shear along it; y+, size, radius"""
    faces, layer = [], []
    with open(path('sonuc', 'pal_yuzey.csv')) as file:
        rows = csv.reader(file, skipinitialspace=True)
        head = [h.strip() for h in next(rows)]
        at = {name: head.index(name) for name in head}
        for row in rows:
            if len(row) < len(head):
                continue
            get = lambda name: float(row[at[name]])
            x = [get(a + '-coordinate') for a in 'xyz']
            area = [get(a + '-face-area') for a in 'xyz']
            shear = [get(a + '-wall-shear') for a in 'xyz']
            p, size = get('pressure'), math.sqrt(sum(a * a for a in area))
            faces.append((x, [p * a for a in area], [t * size for t in shear]))
            layer.append((get('y-plus'), size, math.hypot(x[0], x[1])))
    return faces, layer


def cross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def history():
    """iteration, thrust, torque of one blade"""
    rows = []
    with open(path('sonuc', 'gidis.out')) as file:
        for line in file:
            try:
                rows.append([float(v) for v in line.split()][:3])
            except ValueError:
                continue
    return [r for r in rows if len(r) == 3]


def swing(rows, column):
    last = [r[column] for r in rows[-LAST:]]
    return (max(last) - min(last)) / max(abs(mean(rows, column)), 1e-9)


def mean(rows, column, back=0):
    """over the last iterations, or over as many that ended so many iterations earlier"""
    part = [r[column] for r in rows[:len(rows) - back][-LAST:]]
    return sum(part) / len(part)


def drift(rows, column):
    """by how much the mean has moved in the last iterations"""
    now = mean(rows, column)
    return max(abs(mean(rows, column, back) - now) for back in range(1, LAST + 1)) / max(abs(now), 1e-9)


def main():
    with open(path('veri', 'dil.txt')) as file:
        language = 'tr' if file.read().strip() == 'tr' else 'en'
    words = WORDS[language]
    app, strips = app_values()
    (faces, layer), steps = surface(), history()
    blades, radius = app['blades'], app['D_m'] / 2
    omega = app['rpm'] * math.pi / 30

    # one blade: force and moment about the origin, all of it and its friction; and strip by strip
    force, moment, rub = [0.0] * 3, [0.0] * 3, 0.0
    edges = [s[0] for s in strips] + [strips[-1][1]]
    along = [[0.0] * 6 for _ in strips]
    for x, press, shear in faces:
        f = [a + b for a, b in zip(press, shear)]
        m = cross(x, f)
        for i in range(3):
            force[i] += f[i]
            moment[i] += m[i]
        rub += cross(x, shear)[2]
        r = math.hypot(x[0], x[1])
        k = max(0, min(len(strips) - 1, sum(1 for e in edges if e <= r) - 1))
        for i in range(3):
            along[k][i] += f[i]
            along[k][3 + i] += m[i]

    # the totals are Fluent's own, as mean values; the faces are those of the last iteration and must agree with its values
    thrust, torque = mean(steps, 1) * blades, mean(steps, 2) * blades
    off = max(abs(-force[2] / steps[-1][1] - 1), abs(-moment[2] / steps[-1][2] - 1))
    n, d = app['rpm'] / 60, app['D_m']
    power = torque * omega
    fluent = [thrust, torque, power / 1000, thrust / (app['rho'] * n ** 2 * d ** 4),
              power / (app['rho'] * n ** 3 * d ** 5), thrust * app['V_ms'] / power]
    mine = [app[k] for k in ('T_N', 'Q_Nm', 'P_kW', 'CT', 'CP', 'eta')]

    def number(value, digits):
        text = '%.*f' % (digits, value)
        return text.replace('.', ',') if language == 'tr' else text

    def count(value):
        return '{:,}'.format(int(value)).replace(',', '.' if language == 'tr' else ',')

    def row(name, a, b, digits):
        part = round(100 * (b / a - 1), 1) + 0.0 if a else 0
        diff = '-' if a == 0 else ('+' if part > 0 else '') + number(part, 1)
        return '%-46s%12s%12s%10s' % (name, number(a, digits), number(b, digits), diff)

    head = '%-46s%12s%12s%10s'
    lines = [words['title'], words['compare'] + '. ' + words['inputs'],
             words['point'] % (number(app['V_ms'], 1), count(app['h_m']), count(app['rpm']), number(app['beta75_deg'], 1)),
             words['mesh'] % (count(app['cells']), count(steps[-1][0])), '',
             head % ('', words['app'], words['fluent'], words['diff'])]
    lines += [row(w, a, b, c) for w, a, b, c in zip(words['rows'], mine, fluent, (0, 1, 1, 4, 4, 3))]
    moved = [swing(steps, c) for c in (1, 2)]
    settled = len(steps) >= 2 * LAST + 1 and max(drift(steps, c) for c in (1, 2)) <= STILL and max(moved) <= SWING
    layer = [(y, a) for y, a, r in layer if r < 0.9995 * radius]
    lines += ['', words['settled' if settled else 'moving'] % ((LAST,) + tuple(number(100 * v, 1) for v in moved)),
              words['last'] % number(100 * abs(steps[-1][1] * blades / thrust - 1), 1),
              words['skin'] % number(100 * rub / moment[2], 0),
              words['layer'] % (number(sum(y * a for y, a in layer) / sum(a for _, a in layer), 1),
                                number(max(y for y, _ in layer), 1))]
    if off > 0.01:
        lines.append(words['odd'] % number(100 * off, 1))

    # the moments one blade puts on the hub: the app's from its own strips
    lift = sum(s[2] * (s[1] - s[0]) * (s[0] + s[1]) / 2 for s in strips) / blades
    lines += ['', head % (words['hub'], words['app'], words['fluent'], words['diff']),
              row(words['moments'][0], lift, moment[1], 1),
              row(words['moments'][1], app['Q_Nm'] / blades, -moment[2], 1)]

    # along the blade, one row for about every tenth of the radius
    lines += ['', words['along'], '%-10s%s' % (words['heads'][0], ''.join('%16s%12s' % (
        h, '') for h in words['heads'][1:])), '%-10s' % '' + ('%14s%14s' % (words['app'], words['fluent'])) * 2]
    group = []
    for k, s in enumerate(strips):
        group.append(k)
        a, b = strips[group[0]][0], s[1]
        if b - a >= 0.08 * radius or k == len(strips) - 1:
            width = b - a
            size = [strips[g][1] - strips[g][0] for g in group]
            lines.append('%-10s' % number((a + b) / 2 / radius, 2) + ''.join('%14s' % number(v, 0) for v in (
                sum(strips[g][2] * w for g, w in zip(group, size)) / blades / width,
                -sum(along[g][2] for g in group) / width,
                sum(strips[g][3] * w for g, w in zip(group, size)) / blades / width,
                -sum(along[g][5] for g in group) / width)))
            group = []
    lines += [''] + words['notes']
    file = os.path.join('sonuc', 'karsilastirma.txt')
    with open(path(file), 'w', encoding='utf-8-sig', newline='\r\n') as out:
        out.write('\n'.join(line.rstrip() for line in lines) + '\n')

    loads(app, strips, along, force, moment, -force[2] * blades, -moment[2] * blades, settled)
    for line in lines[5:15]:
        print(line)
    print(words['end'] + file)


def table(name, rows):
    with open(path('sonuc', name), 'w', encoding='utf-8-sig', newline='') as out:
        csv.writer(out, delimiter=';', lineterminator='\r\n').writerows(rows)


def loads(app, strips, along, force, moment, thrust, torque, settled):
    """the files for a structural analysis: decimal point, in every language"""
    g = lambda v: '%.8g' % v
    rows = [['r_from_m', 'r_to_m', 'Fx_N', 'Fy_N', 'Fz_N', 'Mx_Nm', 'My_Nm', 'Mz_Nm',
             'cut_Fy_N', 'cut_Fz_N', 'cut_Mx_Nm', 'cut_My_Nm', 'cut_Mz_Nm']]
    # the cut at r_from: what the blade outside of it pulls on it; moments about the point (r_from, 0, 0)
    for k, s in enumerate(strips):
        out = [sum(a[i] for a in along[k:]) for i in range(6)]
        rows.append([g(v) for v in [s[0], s[1]] + along[k] + [
            out[1], out[2], out[3], out[4] + s[0] * out[2], out[5] - s[0] * out[1]]])
    table('pal_yuku.csv', rows)
    blades = app['blades']
    table('gobek_yuku.csv', [['what', 'Fx_N', 'Fy_N', 'Fz_N', 'Mx_Nm', 'My_Nm', 'Mz_Nm'],
                             ['one blade'] + [g(v) for v in force + moment],
                             ['propeller', '0', '0', g(-thrust), '0', '0', g(-torque)]])
    with open(path('sonuc', 'yukler.inp'), 'w', newline='\r\n') as out:
        out.write('! loads of the air from Fluent%s; N, Nm, rpm; z along the shaft with the air, x along the blade\n'
                  % ('' if settled else ' (NOT SETTLED)'))
        for name, value in [('PR_THRUST', thrust), ('PR_TORQUE', torque), ('PR_RPM', app['rpm']), ('PR_BLADES', blades)] + [
                ('BL_' + n, v) for n, v in zip(('FX', 'FY', 'FZ', 'MX', 'MY', 'MZ'), force + moment)]:
            out.write('%s=%s\n' % (name, g(value)))


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main()
