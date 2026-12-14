import csv, sys, re, os
R = sys.argv[1] if len(sys.argv) > 1 else 'res'
def rd(f): return list(csv.DictReader(open(os.path.join(R, f), encoding='utf-8-sig')))
def c(x, n=2): return f"{float(x):.{n}f}".replace('.', ',')
CL = rd('clasico_txl_resumen.csv'); YO = rd('yolo_txl_resumen.csv'); AP = rd('yolo_txl_AP.csv')
def g(T, m, f, k, key): return [r for r in T if r['metodo'] == m and r['fuente'] == f and r['clase'] == k][0][key]
cl = lambda f, k, key, m='Clásico (completo)': g(CL, m, f, k, key)
yo = lambda f, k, key: g(YO, 'YOLO v4 (SqueezeNet)', f, k, key)
BS = {r['clase']: r for r in rd('bootstrap_F1.csv')}
ACC = {r['fuente']: r for r in rd('wbc_exactitud_comparada.csv')}
DI = rd('wbc_dice.csv')[0]
TV = rd('plaquetas_tophat_validacion.csv'); TT = rd('plaquetas_tophat_test.csv')
log = open(os.path.join(R, 'log_E8_G8.txt'), encoding='utf-8', errors='ignore').read()
m = re.search(r'Solo acierta SVM: (\d+) · solo acierta CNN: (\d+) · chi2 = ([\d.]+) · p = ([\deE.+-]+)', log)
bM, cM, chi2, p = m.groups()
tcl = re.search(r'Clásico: ([\d.]+) s por frotis', log).group(1)
tyo = re.search(r'YOLO v4: ([\d.]+) s por frotis', log).group(1)
S = rd('sistema_completo.csv'); pbc = [r for r in S if r['fuente'] == 'PBC']
okCl = sum(r['tipoPredicho'] == r['tipoReal'] for r in pbc); okYo = sum(r['tipoYOLO'] == r['tipoReal'] for r in pbc)
apd = {r['clase']: float(r['AP50']) for r in AP}
def fmtv(v):
    m = re.match(r'Top-hat r=(\d+), k=(\d+), b\*<(-?\d+)', v)
    return f"radio {m.group(1)}, $k={m.group(2)}$, $b_{{\\min}}={m.group(3)}$" if m else v
def pv(p):
    p = float(p)
    if p < 0.001:
        e = f"{p:.1e}".split('e'); return f"$p={e[0].replace('.', ',')}\\times10^{{{int(e[1])}}}$"
    return f"$p={c(p,3)}$"
macros = {
 'FwbcCl': c(cl('Todas','WBC','F1')), 'FrbcCl': c(cl('Todas','RBC','F1')), 'FpltCl': c(cl('Todas','PLT','F1')),
 'FwbcYo': c(yo('Todas','WBC','F1')), 'FrbcYo': c(yo('Todas','RBC','F1')), 'FpltYo': c(yo('Todas','PLT','F1')),
 'APwbc': c(apd['WBC']), 'AProc': c(apd['RBC']), 'APplt': c(apd['PLT']),
 'AccDM': c(100*float(ACC['Todas']['distanciaMinima']),1), 'AccSVM': c(100*float(ACC['Todas']['SVMlineal']),1), 'AccCNN': c(100*float(ACC['Todas']['CNN']),1),
 'DiceN': c(DI['DiceNucleoMedia']), 'DiceC': c(DI['DiceCelulaMedia']),
 'SisCl': str(okCl), 'SisYo': str(okYo),
 'EscBCDD': '1,69', 'EscPBC': '1,33', 'EscRaabin': '0,77',
 'AblBCDDcomp': c(cl('BCDD','RBC','F1')), 'AblBCDDsinEsc': c(cl('BCDD','RBC','F1','Clásico (sin escala)')),
 'AblRaabinComp': c(cl('Raabin','WBC','precision')), 'AblRaabinSinColor': c(cl('Raabin','WBC','precision','Clásico (sin color)')),
 'PltSinColor': c(cl('Todas','PLT','F1','Clásico (sin color)')),
 'McNemar': f"{bM} frente a {cM} desacuerdos, $\\chi^2={c(chi2,1)}$, {pv(p)}",
 'TiempoCl': c(tcl), 'TiempoYo': c(tyo),
}
# texto del top-hat
base = TV[0]; best = max(TV[1:], key=lambda r: float(r['F1']))
macros['TophatTexto'] = (f"Sin \\emph{{top-hat}} el F1 en validación es {c(base['F1'])}; la mejor variante ({fmtv(best['variante'])}) llega a {c(best['F1'])}, "
  f"con recall {c(best['recall'])} frente a {c(base['recall'])} pero precisión {c(best['precision'])} frente a {c(base['precision'])}. En prueba, el F1 pasa de {c(TT[0]['F1'])} a {c(TT[1]['F1'])}")
with open('numeros.tex', 'w') as f:
    for k, v in macros.items(): f.write(f"\\newcommand{{\\{k}}}{{{v}}}\n")
# Tabla conteo
nom = {'WBC': 'Leucocitos', 'RBC': 'Glóbulos rojos', 'PLT': 'Plaquetas'}
L = [r"\begin{table}[t]", r"\caption{Conteo en 126 frotis de prueba (4 fuentes). F1 con IC del 95\,\% por \emph{bootstrap}}", r"\label{tab:conteo}", r"\centering\small\setlength{\tabcolsep}{3.2pt}",
     r"\begin{tabular}{@{}llccccc@{}}", r"\toprule", r"Célula & Método & $P$ & $R$ & $F_1$ [IC 95\,\%] & MAE \\", r"\midrule"]
for k in ['WBC', 'RBC', 'PLT']:
    b = BS[k]
    L.append(f"\\multirow{{3}}{{*}}{{{nom[k]}}} & Clásico & {c(cl('Todas',k,'precision'))} & {c(cl('Todas',k,'recall'))} & {c(cl('Todas',k,'F1'))} [{c(b['IC_inf_cl'])}; {c(b['IC_sup_cl'])}] & {c(cl('Todas',k,'MAE'))} \\\\")
    L.append(f" & YOLO v4 & {c(yo('Todas',k,'precision'))} & {c(yo('Todas',k,'recall'))} & \\textbf{{{c(yo('Todas',k,'F1'))}}} [{c(b['IC_inf_yo'])}; {c(b['IC_sup_yo'])}] & {c(yo('Todas',k,'MAE'))} \\\\")
    L.append(f" & \\multicolumn{{3}}{{l}}{{\\footnotesize diferencia YOLO$-$clásico}} & {c(b['dif'])} [{c(b['dif_inf'])}; {c(b['dif_sup'])}] & \\\\")
    if k != 'PLT': L.append(r"\midrule")
L += [r"\bottomrule", r"\end{tabular}", r"\\[2pt]\parbox{\columnwidth}{\footnotesize Anotados: 133 leucocitos, 1\,699 glóbulos rojos y 49 plaquetas. MAE: error absoluto medio del conteo por frotis.}", r"\end{table}"]
open('tabla_conteo.tex', 'w').write('\n'.join(L))
# Tabla ablación
L = [r"\begin{table}[t]", r"\caption{Ablación del método clásico: F1 por fuente}", r"\label{tab:ablacion}", r"\centering\small\setlength{\tabcolsep}{4pt}",
     r"\begin{tabular}{@{}llccc@{}}", r"\toprule", r"Fuente & Célula & Completo & Sin color & Sin escala \\", r"\midrule"]
for f in ['BCCD', 'BCDD', 'PBC', 'Raabin', 'Todas']:
    for j, k in enumerate(['WBC', 'RBC']):
        vals = [float(cl(f, k, 'F1', m)) for m in ['Clásico (completo)', 'Clásico (sin color)', 'Clásico (sin escala)']]
        best = max(vals)
        cells = [(f"\\textbf{{{c(v)}}}" if abs(v - best) < 1e-9 else c(v)) for v in vals]
        L.append(f"{f if j == 0 else ''} & {k} & " + ' & '.join(cells) + r" \\")
    if f == 'Raabin': L.append(r"\midrule")
L += [r"\bottomrule", r"\end{tabular}", r"\end{table}"]
open('tabla_ablacion.tex', 'w').write('\n'.join(L))
# Tabla top-hat
srt = [TV[0]] + sorted(TV[1:], key=lambda r: -float(r['F1']))[:4]
L = [r"\begin{table}[t]", r"\caption{Plaquetas con \emph{top-hat} negro (validación; 4 mejores de 12 variantes) y su efecto en prueba}", r"\label{tab:tophat}", r"\centering\small\setlength{\tabcolsep}{3pt}",
     r"\begin{tabular}{@{}lccc@{}}", r"\toprule", r"Variante & $P$ & $R$ & $F_1$ \\", r"\midrule", r"\multicolumn{4}{@{}l}{\emph{Validación (252 frotis)}} \\"]
def vn(s): return 'Sin \\emph{top-hat}' if s == 'Sin top-hat' else '\\emph{Top-hat} ' + fmtv(s)
for r in srt: L.append(f"{vn(r['variante'])} & {c(r['precision'])} & {c(r['recall'])} & {c(r['F1'])} \\\\")
L += [r"\midrule", r"\multicolumn{4}{@{}l}{\emph{Prueba (126 frotis)}} \\"]
for r in TT: L.append(f"{vn(r['variante'])} & {c(r['precision'])} & {c(r['recall'])} & {c(r['F1'])} \\\\")
L += [r"\bottomrule", r"\end{tabular}", r"\end{table}"]
open('tabla_tophat.tex', 'w').write('\n'.join(L))
# Tabla clasificación
L = [r"\begin{table}[t]", r"\caption{Exactitud (\%) en el tipo de leucocito (267 de prueba)}", r"\label{tab:clasif}", r"\centering\small\setlength{\tabcolsep}{4pt}",
     r"\begin{tabular}{@{}lrccc@{}}", r"\toprule", r"Fuente & $n$ & Dist. mínima & SVM lineal & CNN \\", r"\midrule"]
for f in ['PBC', 'CellaVision', 'Jiangxi', 'Todas']:
    a = ACC[f]
    if f == 'Todas': L.append(r"\midrule")
    L.append(f"{f} & {a['n']} & {c(100*float(a['distanciaMinima']),1)} & {c(100*float(a['SVMlineal']),1)} & \\textbf{{{c(100*float(a['CNN']),1)}}} \\\\")
L += [r"\bottomrule", r"\end{tabular}", r"\end{table}"]
open('tabla_clasif.tex', 'w').write('\n'.join(L))
print(macros)
print('okCl', okCl, 'okYo', okYo)
