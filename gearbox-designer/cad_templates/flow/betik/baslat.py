# baslat.py <fluent.exe> <processors> - starts Ansys Fluent for 1_FLUENT.bat, with the Python that comes with Ansys.
# It works in the folder "calisma"; Fluent reads its commands from betik\coz.jou, what it says goes to fluent.txt.
# Ends with 3 when Fluent has written nothing within three minutes. Its first line comes after a few seconds;
# without it Fluent stands in an error box that the option -hidden keeps out of sight, and would wait there for ever.
import os
import subprocess
import sys
import time

limit = float(sys.argv[3]) if len(sys.argv) > 3 else 180    # s; another one only to try this file
said = 'fluent.txt'
quiet = subprocess.DEVNULL
with open(said, 'wb') as out:
    run = subprocess.Popen([sys.argv[1], '3ddp', '-g', '-t' + sys.argv[2], '-hidden', '-wait', '-i', '..\\betik\\coz.jou'],
                           stdin=quiet, stdout=out, stderr=subprocess.STDOUT)
    until = time.time() + limit
    while run.poll() is None and os.path.getsize(said) == 0:
        if time.time() > until:
            subprocess.call(['taskkill', '/T', '/F', '/PID', str(run.pid)], stdout=quiet, stderr=quiet)
            sys.exit(3)
        time.sleep(1)
    run.wait()
