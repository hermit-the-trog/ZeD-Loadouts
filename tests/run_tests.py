"""Run every test of ZeD-GUI: Loadouts (tests/*_sim.lua) outside the game and print one line per test.

    python tests/run_tests.py                 every test
    python tests/run_tests.py boot options    only tests whose name holds one of the words

The tests read ZeD-GUI's own files too (its add-on API, its Settings.lua, its item card, its git history for the
before-and-after comparisons): set ZED_ROOT to the ZeD-UI folder (a git checkout), else ../ZeD-UI beside this add-on
is used. Lua 5.1 comes from the LUA51 environment variable or the VS Code Lua debugger's runtime, as ZeD's run_sims.py
finds it. Exit code 0 when every test reports 0 failed, 1 otherwise. Run from anywhere.
"""
import glob
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.normpath(os.path.join(HERE, '..'))


def find_lua():
    env = os.environ.get('LUA51')
    if env and os.path.isfile(env):
        return env
    pat = os.path.join(os.path.expanduser('~'), '.vscode', 'extensions', 'actboy168.lua-debug-*',
                       'runtime', 'win32-x64', 'lua51', 'lua.exe')
    hits = sorted(glob.glob(pat))
    return hits[-1] if hits else None


COUNT = re.compile(r'(\d+)\s+checks?[^\n]*?(\d+)\s+fail', re.I)


def main():
    lua = find_lua()
    if not lua:
        print('no Lua 5.1 found: set LUA51 to lua.exe')
        return 1
    env = dict(os.environ)
    zed = env.get('ZED_ROOT') or os.path.normpath(os.path.join(ADDON, '..', 'ZeD-UI'))
    if not os.path.isfile(os.path.join(zed, '42', 'mod.info')):
        print('ZeD-GUI not found at ' + zed + ': set ZED_ROOT to the ZeD-UI folder')
        return 1
    env['ZED_ROOT'] = zed
    print('ZeD-GUI: ' + zed)
    words = [w.lower() for w in sys.argv[1:]]
    tests = sorted(glob.glob(os.path.join(HERE, '*_sim.lua')))
    if words:
        tests = [t for t in tests if any(w in os.path.basename(t).lower() for w in words)]
    bad = 0
    for t in tests:
        name = os.path.basename(t)[:-len('_sim.lua')]
        p = subprocess.run([lua, 'tests/' + os.path.basename(t)], cwd=ADDON, env=env, capture_output=True, text=True,
                           errors='replace', timeout=600)
        out = (p.stdout or '') + (p.stderr or '')
        m = None
        for m in COUNT.finditer(out):
            pass
        if m is None:
            lines = out.strip().splitlines()
            print('NO COUNT %s (exit %s): %s' % (name, p.returncode, (lines[-1] if lines else '')[:120]))
            bad += 1
        elif int(m.group(2)) > 0 or p.returncode not in (0, None):
            print('FAIL     %s: %s checks, %s failed' % (name, m.group(1), m.group(2)))
            for line in out.splitlines():
                if line.startswith('FAIL'): print('         ' + line[:160])
            bad += 1
        else:
            print('ok       %s: %s checks' % (name, m.group(1)))
    print('%d tests, %d not clean' % (len(tests), bad))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
