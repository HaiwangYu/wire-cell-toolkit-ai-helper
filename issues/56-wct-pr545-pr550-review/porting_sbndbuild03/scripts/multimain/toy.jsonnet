// A minimal graph per Main: TrackDepos:t<n> -> DumpDepos:d<n>.  named=true gives each Main's Pgrapher its own name.
local n = std.extVar('n'), named = std.extVar('named') == 'true';
[
  { type: 'TrackDepos', name: 't' + n, data: { step_size: 1.0, tracks: [{ time: 0, charge: -1, ray: { tail: { x: 0, y: 0, z: 0 }, head: { x: 10, y: 0, z: 0 } } }] } },
  { type: 'DumpDepos', name: 'd' + n, data: {} },
  { type: 'Pgrapher', name: if named then 'p' + n else '', data: { edges: [{ tail: { node: 'TrackDepos:t' + n }, head: { node: 'DumpDepos:d' + n } }] } },
]
