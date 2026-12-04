// Original Ghost Girl score; offline synthesis, no external samples or dependencies.
// Run from the repository root: node GhostGirl2/tools/render_melancholic_piano.mjs
import fs from 'node:fs';
const pieces = [
  {
    "file": "where_roses_sleep_piano.wav",
    "title": "Where Roses Sleep",
    "bpm": 60,
    "chords": [
      [
        45,
        52,
        60,
        64
      ],
      [
        41,
        48,
        57,
        64
      ],
      [
        48,
        55,
        60,
        67
      ],
      [
        43,
        50,
        59,
        62
      ],
      [
        45,
        52,
        60,
        64
      ],
      [
        41,
        48,
        57,
        60
      ],
      [
        38,
        45,
        57,
        62
      ],
      [
        40,
        47,
        56,
        62
      ]
    ],
    "melodies": [
      [
        [
          0.45,
          69,
          1.8
        ],
        [
          2.5,
          64,
          1.4
        ]
      ],
      [
        [
          0.25,
          65,
          2.4
        ],
        [
          2.9,
          64,
          0.8
        ]
      ],
      [
        [
          0.6,
          67,
          1.2
        ],
        [
          2,
          72,
          1.4
        ],
        [
          3.4,
          71,
          0.5
        ]
      ],
      [
        [
          0.35,
          67,
          2
        ],
        [
          2.65,
          62,
          1.2
        ]
      ],
      [
        [
          0.4,
          64,
          1.2
        ],
        [
          1.9,
          69,
          1.2
        ],
        [
          3.1,
          72,
          0.6
        ]
      ],
      [
        [
          0.4,
          69,
          2.5
        ]
      ],
      [
        [
          0.35,
          65,
          1.3
        ],
        [
          1.9,
          62,
          1.6
        ]
      ],
      [
        [
          0.25,
          64,
          1.3
        ],
        [
          2.05,
          59,
          1
        ]
      ]
    ],
    "soft": 0.95
  },
  {
    "file": "a_light_between_trees_piano.wav",
    "title": "A Light Between Trees",
    "bpm": 60,
    "chords": [
      [
        43,
        50,
        58,
        62
      ],
      [
        39,
        46,
        55,
        62
      ],
      [
        46,
        53,
        58,
        65
      ],
      [
        41,
        48,
        57,
        60
      ],
      [
        43,
        50,
        58,
        62
      ],
      [
        36,
        43,
        55,
        60
      ],
      [
        39,
        46,
        55,
        58
      ],
      [
        38,
        45,
        54,
        60
      ]
    ],
    "melodies": [
      [
        [
          0.55,
          67,
          2.5
        ]
      ],
      [
        [
          0.3,
          65,
          1.3
        ],
        [
          1.9,
          62,
          1.7
        ]
      ],
      [
        [
          0.5,
          65,
          1
        ],
        [
          1.7,
          70,
          1.7
        ]
      ],
      [
        [
          0.8,
          69,
          2.4
        ]
      ],
      [
        [
          0.35,
          67,
          1.3
        ],
        [
          2.1,
          62,
          1.5
        ]
      ],
      [
        [
          0.45,
          60,
          1.5
        ],
        [
          2.3,
          63,
          1.4
        ]
      ],
      [
        [
          0.3,
          67,
          1.6
        ],
        [
          2.2,
          65,
          1.4
        ]
      ],
      [
        [
          0.6,
          62,
          1.4
        ],
        [
          2.25,
          57,
          0.8
        ]
      ]
    ],
    "soft": 0.85
  },
  {
    "file": "unremembered_vows_piano.wav",
    "title": "Unremembered Vows",
    "bpm": 60,
    "chords": [
      [
        38,
        45,
        53,
        57
      ],
      [
        34,
        41,
        50,
        57
      ],
      [
        41,
        48,
        53,
        60
      ],
      [
        36,
        43,
        52,
        55
      ],
      [
        38,
        45,
        53,
        57
      ],
      [
        31,
        38,
        46,
        53
      ],
      [
        34,
        41,
        50,
        53
      ],
      [
        33,
        40,
        49,
        55
      ]
    ],
    "melodies": [
      [
        [
          0.5,
          65,
          2.2
        ],
        [
          2.9,
          64,
          0.8
        ]
      ],
      [
        [
          0.4,
          62,
          1.8
        ],
        [
          2.5,
          57,
          1.2
        ]
      ],
      [
        [
          0.5,
          60,
          1.3
        ],
        [
          1.95,
          65,
          1.6
        ]
      ],
      [
        [
          0.7,
          64,
          2.3
        ]
      ],
      [
        [
          0.35,
          65,
          1.4
        ],
        [
          1.95,
          69,
          1.5
        ]
      ],
      [
        [
          0.5,
          67,
          1.6
        ],
        [
          2.4,
          62,
          1.2
        ]
      ],
      [
        [
          0.35,
          65,
          1.25
        ],
        [
          2,
          62,
          1.4
        ]
      ],
      [
        [
          0.45,
          61,
          1.3
        ],
        [
          2,
          57,
          1.05
        ]
      ]
    ],
    "soft": 0.77
  },
  {
    file: "the_last_lamplight_piano.wav",
    title: "The Last Lamplight",
    bpm: 50,
    soft: 0.72,
    sparse: true,
    // D minor with an open fifth and a brief Dorian lift. Written for the
    // Ashen Catacombs, with space for footsteps and sluice machinery.
    chords: [
      [38, 45, 50, 57], [34, 41, 50, 57], [43, 50, 53, 59],
      [], [38, 45, 53, 57], [36, 43, 52, 55],
      [34, 41, 50, 53], [33, 40, 48, 55], [43, 50, 53, 59],
      [34, 41, 50, 57], [38, 45, 50, 57], [],
    ],
    melodies: [
      [[0.82, 65, 1.55], [2.78, 64, 1.35]],
      [[1.12, 62, 2.05]],
      [[0.65, 59, 1.0], [2.38, 62, 1.4]],
      [[0.56, 57, 1.3]],
      [[0.77, 65, 1.6], [3.02, 69, 0.8]],
      [[1.02, 67, 1.9]],
      [[0.9, 65, 1.4], [2.75, 62, 1.25]],
      [[1.4, 60, 1.6]],
      [[1.02, 62, 1.2], [2.98, 59, 1.0]],
      [[0.68, 57, 1.6]],
      [[1.18, 53, 1.45], [3.12, 50, 1.7]],
      [],
    ],
  },
  {
    file: "the_last_vigil_piano.wav",
    title: "The Last Vigil",
    bpm: 44,
    soft: 0.72,
    sparse: true,
    vigil: true,
    // Keep the falling F–E–D from The Last Lamplight. Let the high register
    // answer twice before the melody returns below middle C.
    chords: [
      [38, 45], [], [34, 41], [], [43, 50], [],
      [38, 45], [36, 43], [], [34, 41], [38, 45], [],
    ],
    melodies: [
      [[1.03, 65, 1.7], [3.01, 64, 1.35]],
      [[0.59, 62, 2.45]], [[2.24, 57, 1.95]], [],
      [[0.76, 62, 1.75], [2.91, 65, 1.40]],
      [[0.84, 69, 2.7]],
      [[1.26, 65, 1.52], [3.19, 64, 1.1]],
      [[0.6, 62, 2.55]], [],
      [[1.92, 57, 1.55]], [[1.25, 53, 1.5], [2.96, 50, 2.9]],
      [],
    ],
  },
  {
    file: "under_the_bell_piano.wav",
    title: "Under the Bell",
    bpm: 46,
    soft: 0.72,
    sparse: true,
    vigil: true,
    chords: [[], [38, 45], [], [34, 41], [], [38, 45], [], []],
    melodies: [
      [[3.5, 65, 1.5]], [[2.81, 64, 1.3]], [[0.56, 62, 2.45]], [],
      [[0.92, 57, 1.8], [3.47, 60, 1.8]], [[1.87, 62, 2.0]], [[0.84, 50, 2.7]], []
    ],
  }
];
function render(piece){
 const rate=16000,beats=60/piece.bpm,bar=4*beats,N=Math.round(piece.chords.length*bar*rate),dry=new Float64Array(N),tau=2*Math.PI;
 let seed=812390;const rng=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296};
 const notes=[];
 for(let b=0;b<piece.chords.length;b++){const c=piece.chords[b],base=b*bar;
   // Low sustained pedal, broken upper voicings, and humanized melody.
   if (piece.vigil) {
     if (c.length > 0) notes.push([base + 0.04, c[0], 3.9, 0.12], [base + 0.49, c[1], 3.45, 0.067]);
   } else if (piece.sparse) {
     if (c.length > 0) {
       notes.push([base + .05, c[0], 3.5, .15]);
       notes.push([base + 1.55, c[1], 2.1, .10]);
       if (b % 4 === 2) notes.push([base + 2.88, c[2], 1.2, .075]);
       if (b % 4 === 0) notes.push([base + 3.38, c[3], .8, .065]);
     }
   } else {
     notes.push([base+.018,c[0],3.1,.23],[base+1.02,c[1],2.65,.145],[base+1.73,c[2],1.9,.12]);
     if(b%2===0)notes.push([base+2.67,c[3],1.12,.105]);else notes.push([base+2.83,c[2],.85,.075]);
   }
   for (const [t,p,d] of piece.melodies[b]) {
     const touch = piece.vigil ? 0.145 + 0.025 * Math.sin((b + t) * 1.9) : (piece.sparse ? .23 : .30) + (rng() - .5) * .045;
     notes.push([base + t, p, d, touch]);
   }
 }
 for(const [start,midi,hold,vel] of notes){const f=440*2**((midi-69)/12),dur=Math.min(6,hold+2.5),offset=Math.round((start+(rng()-.5)*(piece.sparse ? .052 : .012))*rate),phase=rng()*.16;
  const partials=[1,.37,.15,.075,.035,.018,.009];let prev=0;
  for(let i=0;i<Math.floor(dur*rate);i++){
   const t=i/rate,release=Math.max(0,t-hold),attack=Math.min(1,t/.016),env=attack*(.25*Math.exp(-t*5.2)+.75*Math.exp(-t*(midi<55?.69:.96)))*Math.exp(-release*2.7);
   let v=0;for(let h=1;h<=partials.length;h++){const hz=f*h*Math.sqrt(1+.00013*h*h);if(hz>rate*.44)break;
    const decay=Math.exp(-t*(h-1)*.52);const p=tau*hz*t+phase;
    v+=partials[h-1]*decay*(.60*Math.sin(p)+.40*Math.sin(p*(1+.00065*(h===1?1:-1))+.12));
   }
   const noise=(rng()-.5)*Math.exp(-t*100)*.018;prev=.32*prev+.68*(v*env+noise*attack);
   dry[(offset+i+N)%N]+=prev*vel*piece.soft;
  }
 }
 const mix=new Float64Array(N);
 // Circular reflection tails maintain continuity when the musical loop wraps.
 const taps=piece.vigil
   ? [[.041,.09],[.081,.11],[.143,.085],[.227,.07],[.361,.065],[.593,.054],[.823,.048],[1.223,.032],[1.727,.019],[2.143,.01]]
   : [[.071,.11],[.127,.075],[.193,.064],[.283,.047],[.409,.038],[.577,.025],[.811,.018],[1.161,.012]];
 let peak=0;for(let i=0;i<N;i++){let v=dry[i];for(const [d,a] of taps)v+=a*dry[(i+N-Math.round(d*rate))%N];mix[i]=v;peak=Math.max(peak,Math.abs(v))}
 const gain=(piece.vigil ? .31 : piece.sparse ? .48 : .66)/Math.max(peak,.01),out=new Uint8Array(44+N*2),view=new DataView(out.buffer);
 const ascii=(o,s)=>{for(let i=0;i<s.length;i++)out[o+i]=s.charCodeAt(i)};
 ascii(0,"RIFF");view.setUint32(4,out.length-8,true);ascii(8,"WAVE");ascii(12,"fmt ");view.setUint32(16,16,true);view.setUint16(20,1,true);view.setUint16(22,1,true);view.setUint32(24,rate,true);view.setUint32(28,rate*2,true);view.setUint16(32,2,true);view.setUint16(34,16,true);ascii(36,"data");view.setUint32(40,N*2,true);
 let sum=0;for(let i=0;i<N;i++){const val=Math.round(mix[i]*gain*32767);view.setInt16(44+i*2,val,true);sum+=(val/32768)**2;}
 return {out,notes:notes.length,seconds:N/rate,peak:peak*gain,rms:Math.sqrt(sum/N),seam:Math.abs(view.getInt16(44,true)-view.getInt16(out.length-2,true))/32768};
}
const requested = process.argv[2];
if (requested && !pieces.some(piece => piece.file === requested)) {
  throw new Error(`Unknown score filename: ${requested}`);
}
for (const piece of pieces.filter(piece => !requested || piece.file === requested)) { const result=render(piece); fs.writeFileSync('GhostGirl2/assets/audio/'+piece.file, result.out); console.log(piece.title, result.seconds, result.notes, result.peak, result.rms, result.seam); }
