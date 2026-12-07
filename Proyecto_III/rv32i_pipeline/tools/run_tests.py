#!/usr/bin/env python3
"""
run_tests.py - Ensambla, ejecuta el modelo de referencia y simula el RTL.

Para cada prueba tests/<nombre>.s:
  1. Ensambla -> build/<nombre>/prog.hex (+ listado prog.lst)
  2. Ejecuta el ISS -> trace.hex, dmem.hex, meta.hex, regs.hex
  3. Verifica las anotaciones "#@" del .s contra el ISS (valores calculados a
     mano desde el ISA: así el propio modelo también queda verificado)
  4. Simula el RTL con Icarus Verilog o Verilator y lee "RESULT: PASS/FAIL"

Uso:
  python3 tools/run_tests.py                 # todas las pruebas de tests/
  python3 tools/run_tests.py test_alu        # una o varias por nombre
  python3 tools/run_tests.py --random 20     # además, 20 programas aleatorios
  python3 tools/run_tests.py test_mem --vcd --trace
  python3 tools/run_tests.py mi_prog.hex     # un .hex ya ensamblado (p. ej. de RARS)
  python3 tools/run_tests.py --sim verilator # mismo flujo con Verilator
  python3 tools/run_tests.py --prepare-only  # solo genera los archivos de build/
"""
import argparse
import glob
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import rv32i_asm  # noqa: E402
import rv32i_iss  # noqa: E402

EXPECT = re.compile(r'#@\s*(.+?)\s*==\s*(.+?)\s*$')


def check_expectations(src, labels, iss):
    errs = []
    for n, line in enumerate(open(src, encoding='utf-8'), 1):
        m = EXPECT.search(line)
        if not m:
            continue
        lhs, rhs = m.group(1), m.group(2)
        want = eval(rhs, {'__builtins__': {}}, dict(labels)) & 0xFFFFFFFF
        mm = re.fullmatch(r'mem\[(.+)\]', lhs)
        if lhs == 'err':
            got = iss.err
        elif mm:
            a = eval(mm.group(1), {'__builtins__': {}}, dict(labels))
            got = int.from_bytes(iss.dmem[a:a + 4], 'little')
        else:
            got = iss.x[rv32i_asm.reg(lhs)]
        if got != want:
            errs.append(f"  línea {n}: {lhs} = 0x{got:08x}, la anotación dice 0x{want:08x}")
    return errs


def prepare(src):
    name = os.path.splitext(os.path.basename(src))[0]
    out = os.path.join(ROOT, 'build', name)
    os.makedirs(out, exist_ok=True)
    if src.endswith('.hex'):
        # Programa ya ensamblado (por ejemplo, exportado desde RARS)
        words = rv32i_iss.load_hex(src)
        rv32i_asm.write_hex({4 * i: w for i, w in enumerate(words)}, os.path.join(out, 'prog.hex'))
        iss = rv32i_iss.ISS(words)
        iss.run()
        iss.write_outputs(out)
        return name, out, [], iss
    mem, labels, listing = rv32i_asm.assemble(src)
    rv32i_asm.write_hex(mem, os.path.join(out, 'prog.hex'))
    with open(os.path.join(out, 'prog.lst'), 'w') as f:
        for pc, w, s in listing:
            f.write(f"{pc:08x}  {w:08x}  {s}\n")
    iss = rv32i_iss.ISS(rv32i_iss.load_hex(os.path.join(out, 'prog.hex')))
    iss.run()
    iss.write_outputs(out)
    return name, out, check_expectations(src, labels, iss), iss


def compile_rtl(sim):
    """Compila RTL + testbench una sola vez y devuelve el comando base para simular."""
    files = [os.path.join(ROOT, l.strip()) for l in open(os.path.join(ROOT, 'rtl', 'files.f')) if l.strip()]
    files.append(os.path.join(ROOT, 'tb', 'tb_top.sv'))
    os.makedirs(os.path.join(ROOT, 'build'), exist_ok=True)
    if sim == 'icarus':
        vvp = os.path.join(ROOT, 'build', 'tb_top.vvp')
        cmd = ['iverilog', '-g2012', '-o', vvp, '-s', 'tb_top'] + files
        run = ['vvp', '-n', vvp]
    else:
        mdir = os.path.join(ROOT, 'build', 'obj_dir')
        cmd = ['verilator', '--binary', '--timing', '--trace', '-j', '0', '-Wno-fatal', '-Wno-lint', '-Wno-style',
               '-Wno-TIMESCALEMOD', '--top-module', 'tb_top', '-Mdir', mdir, '-o', 'vtb'] + files
        run = [os.path.join(mdir, 'vtb')]
    print(f"Compilando con {sim}...")
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        errs = [l for l in (r.stdout + r.stderr).splitlines() if 'constant selects' not in l]
        sys.exit("Error de compilación:\n" + '\n'.join(errs[-40:]))
    return run


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('tests', nargs='*')
    ap.add_argument('--random', type=int, default=0, help='cantidad de programas aleatorios')
    ap.add_argument('--vcd', action='store_true')
    ap.add_argument('--trace', action='store_true')
    ap.add_argument('--prepare-only', action='store_true')
    ap.add_argument('--sim', choices=['icarus', 'verilator'], default='icarus',
                    help='simulador (por defecto icarus)')
    a = ap.parse_args()

    if a.tests:
        srcs = []
        for t in a.tests:
            if t.endswith('.hex') or os.path.sep in t or '/' in t:
                srcs.append(os.path.abspath(t))
            else:
                srcs.append(os.path.join(ROOT, 'tests', t if t.endswith('.s') else t + '.s'))
    else:
        srcs = sorted(glob.glob(os.path.join(ROOT, 'tests', '*.s')))
    if a.random:
        rdir = os.path.join(ROOT, 'build', 'random_src')
        os.makedirs(rdir, exist_ok=True)
        for seed in range(1, a.random + 1):
            path = os.path.join(rdir, f'random_{seed:03d}.s')
            with open(path, 'w') as f:
                subprocess.run([sys.executable, os.path.join(ROOT, 'tools', 'gen_random.py'),
                                str(seed), '120'], stdout=f, check=True)
            srcs.append(path)

    run = None if a.prepare_only else compile_rtl(a.sim)
    results = []
    for src in srcs:
        try:
            name, out, exp_errs, iss = prepare(src)
        except (rv32i_asm.AsmError, RuntimeError) as e:
            results.append((os.path.basename(src), 'ERROR', '-', '-'))
            print(f"[{os.path.basename(src)}] {e}")
            continue
        if exp_errs:
            results.append((name, 'ANOTACIÓN', '-', '-'))
            print(f"[{name}] el modelo no coincide con las anotaciones #@:\n" + '\n'.join(exp_errs))
            continue
        if a.prepare_only:
            results.append((name, 'PREPARADO', len(iss.trace), '-'))
            continue
        cmd = run + ['+TEST=' + out.replace(os.sep, '/') + '/']
        if a.vcd:
            cmd.append('+VCD')
        if a.trace:
            cmd.append('+TRACE')
        r = subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT)
        ok = 'RESULT: PASS' in r.stdout
        cyc = re.search(r'Ciclos\s*:\s*(\d+)', r.stdout)
        cpi = re.search(r'CPI\s*:\s*([\d.]+)', r.stdout)
        results.append((name, 'PASS' if ok else 'FAIL', cyc.group(1) if cyc else '-', cpi.group(1) if cpi else '-'))
        if not ok or a.trace:
            print(r.stdout)

    print(f"\n{'Prueba':28s} {'Resultado':10s} {'Ciclos':>7s} {'CPI':>6s}")
    for name, res, cyc, cpi in results:
        print(f"{name:28s} {res:10s} {str(cyc):>7s} {str(cpi):>6s}")
    bad = [r for r in results if r[1] not in ('PASS', 'PREPARADO')]
    print(f"\n{len(results) - len(bad)}/{len(results)} pruebas correctas")
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
