#!/usr/bin/env python3
"""Issue 55: row-level model of OmnibusSigProc load_data() -> pad_data() -> unpad_data()
for a split plane, master (93fae5ed) vs PR #560 (843c7cbf).

Each row of m_r_data is labelled: ('w', k) real wire k, ('z',) zero FFT padding row,
('b',) baseline padding row, ('U',) uninitialized (Eigen resize() leaves it unset).
The 2D deconvolution, the wire shift and the time shift are left out: for a delta-like
response they map row r -> row r, so unpad_data() reads the same rows pad_data() wrote.
"""
import sys

def run(nw_blocks, npaths, fixed, nwires=None):
    nwires = sum(nw_blocks) if nwires is None else nwires   # m_nwires (from the anode)
    navg = npaths                       # m_avg_response_nwires = fravg paths
    fft_nwires = nwires + npaths - 1    # fft_flag 0, always padded since 0c1d9f72
    pad = (fft_nwires - nwires) // 2    # m_pad_nwires
    # load_data(): zeros, real wire k at row k + pad
    r = [('z',)] * fft_nwires
    for k in range(nwires):
        r[k + pad] = ('w', k)
    # pad_data()
    temp = list(r)
    if fixed:
        row0, base_rows = pad, nwires
    else:
        row0, base_rows = 0, len(r)
    baseline_rows = [temp[row0 + i] for i in range(base_rows)]
    total = base_rows + len(nw_blocks) * navg
    r = [('U',)] * total
    src, tgt = row0, navg
    for nwb in nw_blocks:
        for i in range(tgt - navg, tgt):
            r[i] = ('b',)
        for i in range(nwb):
            r[tgt + i] = temp[src + i]
        src += nwb
        tgt += navg + nwb
    n_uninit = sum(1 for x in r if x == ('U',))
    n_zero_in_baseline = sum(1 for x in baseline_rows if x == ('z',))
    # unpad_data()
    out = []
    ps = navg
    for nwb in nw_blocks:
        out += r[ps:ps + nwb]
        ps += nwb + navg
    # what sits at output wire k?
    shifts = {}
    wrong_block = 0
    starts = [sum(nw_blocks[:i]) for i in range(len(nw_blocks))]
    def block_of(k):
        b = 0
        for i, s in enumerate(starts):
            if k >= s: b = i
        return b
    for k, x in enumerate(out):
        if x[0] == 'w':
            shifts[k - x[1]] = shifts.get(k - x[1], 0) + 1
            if block_of(k) != block_of(x[1]):
                wrong_block += 1
    present = {x[1] for x in out if x[0] == 'w'}
    dropped = sorted(set(range(nwires)) - present)
    zeros_out = sum(1 for x in out if x == ('z',))
    return dict(nwires=nwires, pad=pad, navg=navg, rows_in=fft_nwires, rows_padded=total,
                uninit_rows=n_uninit, zero_rows_in_baseline=n_zero_in_baseline,
                shift_hist=shifts, wires_in_wrong_block=wrong_block,
                dropped=(dropped[:3] + ['...'] + dropped[-3:]) if len(dropped) > 6 else dropped,
                n_dropped=len(dropped), zero_rows_out=zeros_out)

cases = [("ICARUS ind1", [1056, 1056], 21), ("SBND U/V split test", [992, 992], 21),
         ("SBND W split test", [835, 835], 21)]
# config mismatch: blocks do not add up to the plane's wire count (no check in the code)
cases.append(("W mismatch 832+832 (m_nwires 1670)", [832, 832], 21, 1670))
for case in cases:
    name, blocks, npaths = case[:3]
    nw = case[3] if len(case) > 3 else None
    for fixed in (False, True):
        d = run(blocks, npaths, fixed, nw)
        print(f"{name:36s} {'PR560 ' if fixed else 'master'} " + ", ".join(f"{k}={v}" for k, v in d.items()))
