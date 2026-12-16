<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <title>Qt V4L2 test</title>
  <desc>A monitor showing a test pattern: a body in the main color on a short stand, a screen of five vertical bars (paper, highlight, red, ink, paper) over a dark strip, each piece with a hard shadow. Drawn for the halftone rice.</desc>
  <defs>
    <linearGradient id="main" x1="0" y1="0" x2="1" y2="1">
      <stop stop-color="{{ icon_main }}"/>
      <stop offset="1" stop-color="{{ icon_main_end }}"/>
    </linearGradient>
    <clipPath id="screen"><rect x="112" y="132" width="288" height="196" rx="6"/></clipPath>
  </defs>
  <rect x="216" y="352" width="80" height="40" fill="{{ icon_shadow }}" transform="translate(0 8)"/>
  <rect x="216" y="352" width="80" height="40" fill="{{ icon_mark }}"/>
  <rect x="160" y="384" width="192" height="28" rx="8" fill="{{ icon_shadow }}" transform="translate(0 8)"/>
  <rect x="160" y="384" width="192" height="28" rx="8" fill="{{ icon_paper }}"/>
  <rect x="84" y="104" width="344" height="256" rx="18" fill="{{ icon_shadow }}" transform="translate(0 8)"/>
  <rect x="84" y="104" width="344" height="256" rx="18" fill="url(#main)"/>
  <g clip-path="url(#screen)">
    <rect x="112" y="132" width="58" height="196" fill="{{ icon_paper }}"/>
    <rect x="170" y="132" width="58" height="196" fill="{{ icon_mark }}"/>
    <rect x="228" y="132" width="58" height="196" fill="{{ icon_red }}"/>
    <rect x="286" y="132" width="58" height="196" fill="{{ icon_ink }}"/>
    <rect x="344" y="132" width="58" height="196" fill="{{ icon_paper }}"/>
    <rect x="112" y="282" width="288" height="46" fill="{{ icon_shadow }}"/>
    <rect x="132" y="296" width="60" height="18" fill="{{ icon_paper }}"/>
  </g>
  <rect x="112" y="132" width="288" height="196" rx="6" fill="none" stroke="{{ icon_edge }}" stroke-width="4"/>
</svg>
